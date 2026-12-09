# Pre-deployment checklist (Android, first release)

Do Supabase and Firebase steps on dev first, then prod.

## App assets
- [x] App icon (including Android adaptive icon), replacing the current one (gauge icon; dev has a DEV banner; iOS dark and tinted variants; sources in `logos/app-icons/`)
- [x] Play Store icon (512 x 512) and feature graphic (1024 x 500): `logos/store/` (`generate.sh` rebuilds them from the SVGs)
- [x] Phone screenshots: 5 framed 1080 x 1920 images in `logos/store/screenshots/` (garage, trips, trip privacy, add vehicle, sign-in; dark mode). `generate.sh` rebuilds them from `src/`. Later: add Home, fuel, expenses, oil change, a trip on the map, monthly summary
- [x] Splash screen with the app logo (native: theme surface colour with the icon centred, light and dark)
- [x] Store listing text: short and full description (drafted in chat 2026-12-08; enter in Main store listing). Category Auto & Vehicles; up to 5 tags (vehicle management, fuel/mileage, expenses, trips, motorcycle)

## Domain and email
- [x] Buy a domain: `getwheelwise.com` on Cloudflare Registrar (auto-renew off: renew by hand before December 2027); `www` too, both connected to the website worker (source in `../wheelwise-site`, its own git repo)
- [x] Support address: `support@getwheelwise.com` forwards to Gmail (Cloudflare Email Routing); website contact address updated
- [x] Redeploy the website with the new contact address (`npx wrangler deploy --assets public --name wheelwise` from `../wheelwise-site`)
- [x] DMARC record (`p=none`); tighten to `quarantine` once sending is stable
- [x] Custom SMTP on dev: Resend (`no-reply@getwheelwise.com`, SPF and DKIM on `send.`), auth email rate limit raised to 30/hour; tested sign-up end to end
- [x] Custom SMTP on prod: separate Resend API key (`supabase-prod`, kept in the git-ignored `supabase/.env` as `RESEND_PROD_SMTP_PASS`), set by `supabase config push`
- [x] DNSSEC enabled for the domain (2026-12-09; DS record published by Cloudflare Registrar, validates on 1.1.1.1)

## Supabase
- [x] Create the prod project: `wheelwise-prod` (ref `ulvnjpwbnnzswbndtagn`, ap-south-1, Free plan; DB password in the macOS Keychain as `wheelwise-prod-db`); `.env.prod` filled (only public values, never the service-role key)
- [ ] Upgrade to Pro before the public launch (Free pauses after a week without activity and has no backups)
- [x] Prod only: keep-alive cron so the Free project doesn't pause before the Pro upgrade: Cloudflare Worker `wheelwise-supabase-keep-alive` (source in `infra/keep-alive/`), 06:00 UTC every second day, reads one `faqs` row with the publishable key (worker secrets `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`). Failed runs show in the worker's Cloudflare logs. After upgrading to Pro: `npx wrangler delete` from `infra/keep-alive/` and remove the folder
- [x] `supabase link --project-ref <ref>` and `supabase db push` (all migrations applied; RLS on every table, private buckets, `pg_cron` and `pg_net` installed). Relink to dev afterwards.
- [x] Check the `wheelwise-monthly-summary` job exists (`select * from cron.job;`)
- [ ] Check Realtime works for vehicles (publication includes `vehicles`; test in the prod app)
- [x] Auth: password length 8, email confirmations on, OTP length 6, expiry 3600 s; site URL and redirect URLs as in dev. Prod config lives in `supabase/config.toml` under `[remotes.prod]`: check with `supabase config diff --project-ref ulvnjpwbnnzswbndtagn`, apply with `supabase config push --project-ref ulvnjpwbnnzswbndtagn`
- [x] Email templates: `supabase/templates/` for dev, `supabase/templates/prod/` for prod (pushed with the config)
- [x] `supabase functions deploy delete-account`
- [ ] Test account deletion on prod with a throwaway account (Auth, `profiles` and Storage cleared)
- [ ] Add real FAQ content through a migration

## Push notifications
Dev is set up and tested end to end (app open, background, closed). Prod is not done yet: repeat each step below for the prod Firebase and Supabase projects.

- [x] Firebase project with Android apps `com.wheelwise.app.dev` and `com.wheelwise.app` (prod: `wheelwise-prod-e65c`)
- [x] Env files: `FIREBASE_PROJECT_ID`, `FIREBASE_SENDER_ID`, `FIREBASE_ANDROID_API_KEY`, `FIREBASE_ANDROID_APP_ID` (don't commit `google-services.json`)
- [x] `supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat key.json)" SEND_PUSH_SECRET=<random>`, then delete the key file
- [x] `supabase functions deploy send-push`
- [x] Vault: `select vault.create_secret('https://<ref>.supabase.co/functions/v1/send-push', 'send_push_url');` and `select vault.create_secret('<SEND_PUSH_SECRET>', 'send_push_secret');`

## Google sign-in
Dev is set up and tested on iOS and Android: sign-in works. Prod is not done yet: repeat each step below for prod.

- [x] OAuth consent screen, published (prod: in `wheelwise-prod-e65c`, no logo so no brand verification)
- [x] Web client ID, iOS client IDs, and Android client IDs for both packages with debug and upload SHA-1
- [x] Prod: Android client "Wheelwise Android (prod, Play signing)" with the Play app signing SHA-1 (classical key), plus clients for the post-quantum SHA-1 and for the certificate Play installs actually report: `64:3B:E4:BD:1E:28:9E:BA:FD:A6:30:44:4F:A2:63:2E:D2:DB:46:A7` (read from the installed app, not shown first in Play Console). A missing SHA-1 shows the account picker, then fails as "canceled", so the app shows no error. Check with the signed universal APK from App bundle explorer and `apksigner verify --print-certs`. Google sign-in confirmed on a closed-testing install 2026-12-09
- [x] `GOOGLE_WEB_CLIENT_ID` and `GOOGLE_IOS_CLIENT_ID` in the env files; prod iOS URL scheme (`GOOGLE_REVERSED_CLIENT_ID`) in the `-prod` build configurations
- [x] Enable Google in Supabase with the Web (first) and iOS client IDs; leave "Skip nonce check" off (prod: `[remotes.prod.auth.external.google]`, secret in `supabase/.env` as `GOOGLE_PROD_CLIENT_SECRET`)
- [ ] Confirm the "By continuing, you agree..." notice is enough consent

## Maps
- [x] Public `pk.` token in `MAPBOX_ACCESS_TOKEN` (no URL restrictions). Dev and prod share one token for now: a second token needs a payment method on the Mapbox account
- [ ] Before the public launch: add a payment method and give prod its own token

## Release build
- [x] Android upload keystore: `~/keys/wheelwise/upload-keystore.jks` (alias `upload`, password in the macOS Keychain as `wheelwise-upload-keystore`), read through the git-ignored `android/key.properties`. Backed up to Google Drive; keep the password in a password manager, not next to the file. Upload key SHA-1 `9D:F7:1D:28:2B:7A:CB:17:DB:15:2E:5D:1F:3B:34:CE:1A:A6:15:5E`
- [x] Play App Signing (on by default when the first bundle is uploaded; first bundle uploaded to closed testing 2026-12-08); note the app signing key SHA-1 for Google sign-in
- [ ] Set the release version in `pubspec.yaml` and `lib/app/config/app_info.dart` (`0.1.0+1` for closed testing; raise the build number for every upload)
- [x] Build the prod app bundle (`fvm flutter build appbundle --flavor prod -t lib/main_prod.dart`; signed with the upload key)

## Play Console
- [x] Developer account verified (approved 2026-12-07)
- [ ] Closed testing: sent for review on Alpha 2026-12-09. Then at least 12 testers opted in for 14 days (confirm the current rule) before applying for production
  - [x] Alpha approved 2026-12-09; 2 testers added and installed from the Play Store (plus the owner through early access)
  - Tester access: the tester must be signed in to the Play Store with the exact account on the list. "Item not found" means the wrong account, not opted in yet, or the change hasn't reached them yet. The opt-in link and the Android link both work once the account matches
  - [ ] Reach at least 12 opted-in testers, then keep them for 14 days in a row
  - Note: a Play Store link shows no WhatsApp/social preview until the app is in production (the page is hidden from anonymous visitors). For previews before then, link to a page on getwheelwise.com with Open Graph tags
- [x] Privacy policy and account deletion URLs (`https://getwheelwise.com/privacy`, `https://getwheelwise.com/delete-account`); terms `https://getwheelwise.com/terms`
- [x] App access: review account on prod (`minhalnadeem+playreview@gmail.com`, email and password, sample data; keep it for every review) with instructions
- [x] Declarations: financial features none, health none, ads none, news no, government no, target audience 18+, content rating questionnaire (all no), trader status "not a trader" (free, individual; revisit if monetized)
- [x] Data safety answers, including Mapbox telemetry; name Mapbox in the Privacy Policy (done on the site). Collected: precise location, name, email, user IDs, address (city), phone, photos, user content, device IDs; shared with Mapbox (telemetry): location, app interactions, device IDs. Open decision: turn Mapbox telemetry off by default, which removes the "shared" answers
- [x] Location foreground service declaration: Location → "Background location updates: Other", user-started trip tracking; unlisted YouTube demo video (muted)
- [ ] Review camera, photo and location permission texts

## Bugs to fix before launch
- [ ] Trip detail: the map shows no route for a recorded trip (seen on prod, 2026-12-09). The map showed, without line or markers, while the live map drew fine: the one-time draw ran before the style loaded. Fixed by setting up the annotations in `onStyleLoadedListener`; confirm on the next closed-testing build

## Launch marketing (prep before the public release)
- [ ] Short promo video (15-30 s, portrait) for Instagram, TikTok, YouTube Shorts and WhatsApp status: garage, fuel, expenses, a trip on the map, monthly summary
- [ ] Launch post text for each channel, with the Play Store link
- [ ] Optional: Play Store promo video (YouTube link in the main store listing)
