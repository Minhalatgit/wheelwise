// Deletes the calling user's account (PLAN.md feature 14, store requirement).
//
// 1. Verifies the caller's access token with the auth server.
// 2. Removes every file under `<uid>/` in the user's storage buckets.
// 3. Deletes the user's vehicles with the service role (see below).
// 4. Deletes the auth user with the service role. Every user table references
//    auth.users with `on delete cascade`, so the remaining rows go with it.
//
// Why step 3: the cascade from auth.users runs as `supabase_auth_admin`, and
// the `vehicles_reassign_default` delete trigger (security invoker) then
// fails with "permission denied for table vehicles", so the auth server
// answers "Database error deleting user". Deleting the vehicles first, as
// the service role, avoids that. The vehicles branch fixes the trigger
// (migration 20261203112223_vehicles_reassign_default_security_definer);
// this step is removed when that is merged into this branch.
//
// Storage is emptied first: if that fails the account still exists and the
// user can simply try again.
//
// The service-role key comes from the function's environment (provided by
// Supabase), never from the app. `verify_jwt` is off in config.toml because
// the token is checked here with `auth.getUser`, which also works with the
// asymmetric JWT signing keys.
//
// Responses: 200 `{ "deleted": true }`, 401 without a valid user token,
// 405 for anything but POST, 500 if deleting failed.
import "@supabase/functions-js/edge-runtime.d.ts";
import { createClient, type SupabaseClient } from "@supabase/supabase-js";

const USER_BUCKETS = ["avatars", "receipts", "support-attachments"];
const PAGE_SIZE = 1000;

function json(body: Record<string, unknown>, status: number): Response {
  return Response.json(body, { status });
}

/** Removes every object under `folder/` in `bucket`, including subfolders. */
async function emptyFolder(
  admin: SupabaseClient,
  bucket: string,
  folder: string,
): Promise<void> {
  while (true) {
    const { data: entries, error } = await admin.storage
      .from(bucket)
      .list(folder, { limit: PAGE_SIZE });
    if (error) throw error;
    if (!entries || entries.length === 0) return;

    const files: string[] = [];
    for (const entry of entries) {
      const path = `${folder}/${entry.name}`;
      // Folders are listed without an id.
      if (entry.id === null) {
        await emptyFolder(admin, bucket, path);
      } else {
        files.push(path);
      }
    }
    if (files.length === 0) return;

    const { data: removed, error: removeError } = await admin.storage
      .from(bucket)
      .remove(files);
    if (removeError) throw removeError;
    if (!removed || removed.length === 0) {
      throw new Error(`Could not remove files in ${bucket}/${folder}`);
    }
  }
}

Deno.serve(async (req) => {
  if (req.method !== "POST") {
    return json({ error: "method_not_allowed" }, 405);
  }

  const token = req.headers.get("Authorization")?.replace(/^Bearer\s+/i, "");
  if (!token) {
    return json({ error: "missing_token" }, 401);
  }

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false, autoRefreshToken: false } },
  );

  const { data, error } = await admin.auth.getUser(token);
  if (error || !data.user) {
    return json({ error: "invalid_token" }, 401);
  }
  const userId = data.user.id;

  try {
    for (const bucket of USER_BUCKETS) {
      await emptyFolder(admin, bucket, userId);
    }
    const { error: vehiclesError } = await admin
      .from("vehicles")
      .delete()
      .eq("user_id", userId);
    if (vehiclesError) throw vehiclesError;
    const { error: deleteError } = await admin.auth.admin.deleteUser(userId);
    if (deleteError) throw deleteError;
  } catch (e) {
    console.error("delete-account failed", userId, e);
    return json({ error: "delete_failed" }, 500);
  }

  return json({ deleted: true }, 200);
});
