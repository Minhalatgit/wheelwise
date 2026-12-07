# Pre-deployment checklist (Android, first release)

Do Supabase and Firebase steps on dev first, then prod.

## App assets
- [x] App icon (including Android adaptive icon), replacing the current one (gauge icon; dev has a DEV banner; iOS dark and tinted variants; sources in `logos/app-icons/`)
- [ ] Play Store icon (512 x 512) and feature graphic (1024 x 500)
- [ ] Phone screenshots of the main screens
- [x] Splash screen with the app logo (native: theme surface colour with the icon centred, light and dark)
- [ ] Store listing text: short and full description

## Domain and email
- [x] Buy a domain: `getwheelwise.com` on Cloudflare Registrar (auto-renew off: renew by hand before December 2027); `www` too, both connected to the website worker (source in `../wheelwise-site`, its own git repo)
- [x] Support address: `support@getwheelwise.com` forwards to Gmail (Cloudflare Email Routing); website contact address updated
- [x] Redeploy the website with the new contact address (`npx wrangler deploy --assets public --name wheelwise` from `../wheelwise-site`)
- [x] DMARC record (`p=none`); tighten to `quarantine` once sending is stable
- [x] Custom SMTP on dev: Resend (`no-reply@getwheelwise.com`, SPF and DKIM on `send.`), auth email rate limit raised to 30/hour; tested sign-up end to end
- [ ] Custom SMTP on prod: separate Resend API key, same settings
- [ ] DNSSEC enabled for the domain

## Supabase
- [ ] Create the prod project; fill `.env.prod` (only public values, never the service-role key)
- [ ] `supabase link --project-ref <ref>` and `supabase db push` (needs `pg_cron` and `pg_net`)
- [ ] Check the `wheelwise-monthly-summary` job exists (`select * from cron.job;`)
- [ ] Check Realtime works for vehicles
- [ ] Auth: password length 8, email confirmations on, OTP length 6, expiry 3600 s
- [ ] Email templates: `supabase/templates/` for dev, `supabase/templates/prod/` for prod
- [ ] `supabase functions deploy delete-account`, then test with a throwaway account (Auth, `profiles` and Storage cleared)
- [ ] Add real FAQ content through a migration

## Push notifications
Dev is set up and tested end to end (app open, background, closed). Prod is not done yet: repeat each step below for the prod Firebase and Supabase projects.

- [ ] Firebase project with Android apps `com.wheelwise.app.dev` and `com.wheelwise.app`
- [ ] Env files: `FIREBASE_PROJECT_ID`, `FIREBASE_SENDER_ID`, `FIREBASE_ANDROID_API_KEY`, `FIREBASE_ANDROID_APP_ID` (don't commit `google-services.json`)
- [ ] `supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat key.json)" SEND_PUSH_SECRET=<random>`, then delete the key file
- [ ] `supabase functions deploy send-push`
- [ ] Vault: `select vault.create_secret('https://<ref>.supabase.co/functions/v1/send-push', 'send_push_url');` and `select vault.create_secret('<SEND_PUSH_SECRET>', 'send_push_secret');`

## Google sign-in
Dev is set up and tested on iOS and Android: sign-in works. Prod is not done yet: repeat each step below for prod.

- [ ] OAuth consent screen, published
- [ ] Web client ID, iOS client IDs, and Android client IDs for both packages with debug, upload and Play signing SHA-1
- [ ] `GOOGLE_WEB_CLIENT_ID` and `GOOGLE_IOS_CLIENT_ID` in the env files
- [ ] Enable Google in Supabase with the Web (first) and iOS client IDs; leave "Skip nonce check" off
- [ ] Confirm the "By continuing, you agree..." notice is enough consent

## Maps
- [ ] Mapbox account with payment method; public `pk.` token in `MAPBOX_ACCESS_TOKEN` (separate dev and prod, no URL restrictions)

## Release build
- [ ] Android upload keystore (kept out of the repo) and Play App Signing
- [ ] Set the release version in `pubspec.yaml` and `lib/app/config/app_info.dart`
- [ ] Build the prod app bundle

## Play Console
- [x] Developer account verified (approved 2026-12-07)
- [ ] Closed testing: at least 12 testers for 14 days (confirm the current rule)
- [ ] Privacy policy and account deletion URLs (`https://getwheelwise.com/privacy`, `https://getwheelwise.com/delete-account`)
- [ ] Data safety answers, including Mapbox telemetry; name Mapbox in the Privacy Policy
- [ ] Location foreground service declaration (usually with a demo video)
- [ ] Review camera, photo and location permission texts
