// Sends one in-app notification to the user's devices through FCM HTTP v1.
//
// Called by the `notifications_send_push` trigger, not by the app.
// `verify_jwt` is off in config.toml; the caller proves itself with the
// `x-push-secret` header, which must equal the SEND_PUSH_SECRET secret.
//
// Secrets: SEND_PUSH_SECRET and FIREBASE_SERVICE_ACCOUNT (the service-account
// JSON). SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY are provided by Supabase.
//
// Body: `{ "notification_id": "<uuid>" }`. Responses: 200
// `{ "sent": n, "removed": n }`, 400, 401, 404, 405 or 500.
import "@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "@supabase/supabase-js";
import { pushText } from "./text.ts";
import { accessToken, type ServiceAccount, sendToDevice } from "./fcm.ts";

function json(body: Record<string, unknown>, status: number): Response {
  return Response.json(body, { status });
}

Deno.serve(async (req) => {
  if (req.method !== "POST") {
    return json({ error: "method_not_allowed" }, 405);
  }

  const secret = Deno.env.get("SEND_PUSH_SECRET");
  if (!secret || req.headers.get("x-push-secret") !== secret) {
    return json({ error: "unauthorized" }, 401);
  }

  try {
    const { notification_id: id } = await req.json().catch(() => ({}));
    if (typeof id !== "string") return json({ error: "bad_request" }, 400);

    const account: ServiceAccount = JSON.parse(
      Deno.env.get("FIREBASE_SERVICE_ACCOUNT") ?? "",
    );
    const admin = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
      { auth: { persistSession: false, autoRefreshToken: false } },
    );

    const { data: notification, error } = await admin
      .from("notifications")
      .select("id, user_id, type, payload")
      .eq("id", id)
      .maybeSingle();
    if (error) throw error;
    if (!notification) return json({ error: "not_found" }, 404);

    const text = pushText(notification.type, notification.payload);
    if (!text) return json({ sent: 0, removed: 0 }, 200);

    const { data: devices, error: devicesError } = await admin
      .from("device_tokens")
      .select("id, token")
      .eq("user_id", notification.user_id);
    if (devicesError) throw devicesError;
    if (devices.length === 0) return json({ sent: 0, removed: 0 }, 200);

    const bearer = await accessToken(account);
    let sent = 0;
    const gone: string[] = [];
    for (const device of devices) {
      const result = await sendToDevice(account.project_id, bearer, {
        // The app saves Firebase Installation IDs in the `token` column.
        fid: device.token,
        notification: text,
        data: { type: notification.type, notification_id: notification.id },
      });
      if (result === "sent") sent++;
      if (result === "unregistered") gone.push(device.id);
    }

    if (gone.length > 0) {
      const { error: removeError } = await admin
        .from("device_tokens")
        .delete()
        .in("id", gone);
      if (removeError) throw removeError;
    }
    return json({ sent, removed: gone.length }, 200);
  } catch (e) {
    console.error("send-push failed", e);
    return json({ error: "send_failed" }, 500);
  }
});
