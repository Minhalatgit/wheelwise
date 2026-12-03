# Production readiness

Everything that must be done before Wheelwise goes to real users. Feature branches add an item here whenever they find a prod-only step. Owner: **you** unless noted; tick items off as they're done.

## Supabase (prod project)

| # | Item | Notes | Status |
|---|---|---|---|
| 1 | Apply all migrations | `supabase link --project-ref <prod>` then `supabase db push`. Never edit the schema in the dashboard. | ☐ |
| 2 | Auth settings | Minimum password length **8**, **email confirmations on**, OTP length **6**, OTP expiry **3600 s** (same as `supabase/config.toml`). Do the same on the dev project. | ☐ |
| 3 | Email templates | Paste `supabase/templates/prod/confirmation.html` (Confirm signup, subject "Your Wheelwise verification code") and `supabase/templates/prod/recovery.html` (Reset password, subject "Your Wheelwise password reset code"). The dev project uses the plain templates in `supabase/templates/`. | ☐ |
| 4 | Custom SMTP | The built-in mailer sends only a few emails per hour. Set up an SMTP provider with a sending domain (SPF, DKIM, DMARC), then raise the auth email rate limit. Until then users hit "Too many attempts" quickly. | ☐ |
| 5 | Real FAQ content | `supabase/seed.sql` only has local samples. Add the real FAQs through a migration. | ☐ |
| 6 | Secrets | Service-role key only in Supabase secrets (Edge Functions), never in the app or `.env.prod`. `.env.prod` holds only `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`. | ☐ |
| 7 | Edge Function `delete-account` | Built (`supabase/functions/delete-account/`). Deploy with `supabase functions deploy delete-account` to dev and prod. `config.toml` sets `verify_jwt = false` for it (the function checks the caller's token itself with `auth.getUser`), so deploy from the repo so that setting goes with it. It uses the `SUPABASE_URL` / `SUPABASE_SERVICE_ROLE_KEY` that Supabase provides to every function; nothing to set by hand. If legacy API keys are ever disabled on a project, switch the function to a secret key (`SUPABASE_SECRET_KEYS`) first. After deploying, delete a throwaway account from the app and check it's gone from Auth, `profiles` and Storage. | ☐ |

## Decisions still needed

| # | Item | Unblocks |
|---|---|---|
| 8 | **Google OAuth client IDs** | Web client ID plus iOS and Android IDs for `com.wheelwise.app` and `.dev` (Android needs the debug, upload and Play signing SHA-1s). Add them to `.env.*` and Supabase's Google provider. Unblocks Google sign-in. |
| 8a | **Apple Developer account** | Sign in with Apple capability on both App IDs; add both bundle IDs to Supabase's Apple provider. |
| 8b | **Google Maps API keys** | Google Cloud project with billing; keys per platform and flavor. Until then trip maps don't display. |
| 9 | **Support email domain** | "Email us" (`mailto:` via `url_launcher`), and the SMTP sender address (item 4). |
| 10 | **Terms and Privacy Policy URLs** | Sign-up links, store listings (both stores require a privacy policy URL). |

## Trip tracking (PLAN.md phase 2)

| # | Item | Notes | Status |
|---|---|---|---|
| 23 | Google Maps keys (item 8b) | Enable "Maps SDK for Android" and "Maps SDK for iOS". Create keys restricted by package name and signing SHA-1 (Android) and by bundle ID (iOS), then set `GOOGLE_MAPS_API_KEY_ANDROID` and `GOOGLE_MAPS_API_KEY_IOS` in `.env.dev` / `.env.prod` and rebuild. Check the map on both platforms; it has only been seen as a placeholder. | ☐ |
| 24 | Trip migration on hosted Supabase | `20261204100000_trip_saved_and_monthly_summary.sql` needs the `pg_cron` extension. After `supabase db push`, check that the `wheelwise-monthly-summary` job exists (`select * from cron.job;`). | ☐ |
| 25 | Store declarations for location | Play Console: declare the location foreground service (usually with a demo video). App Store review notes: explain the `location` background mode. The app asks for "While using" location only. | ☐ |
| 26 | Test trips on real devices | Locked screen, background, swiped away, force-quit, permission refusals, distance against the odometer, battery use. Full list in `docs/decisions/trips.md`. | ☐ |

## Features that must ship before launch

| # | Item | Notes |
|---|---|---|
| 11 | Delete account | Store requirement (PLAN.md step 8). Play also needs an account deletion web URL. |
| 12 | Google + Apple sign-in | PLAN.md step 9; needs items 8 and 8a to work on devices. On iOS, Apple requires Sign in with Apple next to Google. |
| 13 | Admin dashboard for support tickets | Decided 2026-12-03: tickets are read in a separate admin dashboard, built later. Until then, read `support_tickets` in the Supabase dashboard. |

## Stores and release

| # | Item | Notes | Status |
|---|---|---|---|
| 14 | Android release signing | Upload keystore, kept out of the repo; Play App Signing on. | ☐ |
| 15 | iOS signing | Apple Developer account, distribution certificate and profiles for the prod bundle ID. | ☐ |
| 16 | Privacy declarations | App Store privacy labels and Play Data safety (email, name, phone, city, photos, location in phase 2). | ☐ |
| 17 | Permission texts | Review camera / photo library and location usage texts in `Info.plist` and Android. | ☐ |
| 18 | Phase 3 push | APNs key and Firebase service account in Supabase secrets (PLAN.md section 8). | ☐ |
| 19 | Final check | Prod flavor on real iOS and Android devices, light and dark, sign-up → verify → reset password with real emails. | ☐ |
