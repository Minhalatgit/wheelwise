// Keeps the Free-plan prod Supabase project from pausing after a week idle.
// Delete this worker after upgrading to Pro (docs/PRE_DEPLOYMENT.md).
export default {
  async scheduled(_event, env) {
    const res = await fetch(`${env.SUPABASE_URL}/rest/v1/faqs?select=id&limit=1`, {
      headers: { apikey: env.SUPABASE_PUBLISHABLE_KEY },
    });
    // Throwing marks the run as failed in the worker's Cloudflare logs.
    if (!res.ok) throw new Error(`Supabase answered ${res.status}: ${await res.text()}`);
  },
};
