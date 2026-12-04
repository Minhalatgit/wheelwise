# Pre-deployment checklist (Android, first release)

Do Supabase and Firebase steps on dev first, then prod.

## App assets
- [ ] App icon (including Android adaptive icon), replacing the current one
- [ ] Play Store icon (512 x 512) and feature graphic (1024 x 500)
- [ ] Phone screenshots of the main screens
- [ ] Splash screen with the app logo
- [ ] Store listing text: short and full description

## Domain and email
- [ ] Buy a domain; connect it to the website (now https://wheelwise.minhalnadeem.workers.dev, source in `../wheelwise-site`, not under version control)
- [ ] Set up the support address; replace the temporary contact address on the website
- [ ] Set `TERMS_URL`, `PRIVACY_URL`, `SUPPORT_EMAIL` in both env files
- [ ] Custom SMTP (SPF, DKIM, DMARC), then raise the auth email rate limit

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
- [ ] Firebase project with Android apps `com.wheelwise.app.dev` and `com.wheelwise.app`
- [ ] Env files: `FIREBASE_PROJECT_ID`, `FIREBASE_SENDER_ID`, `FIREBASE_ANDROID_API_KEY`, `FIREBASE_ANDROID_APP_ID` (don't commit `google-services.json`)
- [ ] `supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat key.json)" SEND_PUSH_SECRET=<random>`, then delete the key file
- [ ] `supabase functions deploy send-push`
- [ ] Vault: `select vault.create_secret('https://<ref>.supabase.co/functions/v1/send-push', 'send_push_url');` and `select vault.create_secret('<SEND_PUSH_SECRET>', 'send_push_secret');`

## Google sign-in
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
- [ ] Developer account verified (under review as of 2026-12-05)
- [ ] Closed testing: at least 12 testers for 14 days (confirm the current rule)
- [ ] Privacy policy and account deletion URLs
- [ ] Data safety answers, including Mapbox telemetry; name Mapbox in the Privacy Policy
- [ ] Location foreground service declaration (usually with a demo video)
- [ ] Review camera, photo and location permission texts

## Testing on real devices (prod flavor)
- [ ] Every screen in light and dark
- [ ] Sign-up, verify email, reset password with real emails
- [ ] Google sign-in: new, returning, existing email, cancel, delete account
- [ ] Trips: screen locked, background, swiped away, force-quit, permission refusals, distance, battery, including an aggressive-battery phone
- [ ] Map tiles, route, markers and theme switching
- [ ] Push: app open, background, closed; tap; log out; permission prompt on Android 13+
- [ ] Oil change reminders, camera and gallery uploads
- [ ] Terms, Privacy Policy and Email us links
