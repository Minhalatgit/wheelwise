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
| 8 | **Google OAuth client IDs** | Code is in place; setup steps under "Google and Apple sign-in" below. Unblocks Google sign-in. |
| 8a | **Apple Developer account** | Code is in place; setup steps under "Google and Apple sign-in" below. Unblocks Sign in with Apple. |
| 8b | **Mapbox access token** | Mapbox account and a public (`pk.`) token. Without a payment method Mapbox only gives a limited trial (100 monthly active users for mobile maps). Until a token is set, trip maps don't display. |
| 9 | **Support email domain** | "Email us" (`mailto:` via `url_launcher`), and the SMTP sender address (item 4). |
| 10 | **Terms and Privacy Policy URLs** | Sign-up links, store listings (both stores require a privacy policy URL). |

## Trip tracking (PLAN.md phase 2)

| # | Item | Notes | Status |
|---|---|---|---|
| 23 | Mapbox token (item 8b) | Create a Mapbox account, then set `MAPBOX_ACCESS_TOKEN` in `.env.dev` / `.env.prod` to a public `pk.` token (public scopes only; **no URL restrictions**, which don't work with the mobile SDK) and rebuild. No secret download token is needed. Use separate tokens for dev and prod once the account can create more than one. Before launch add a payment method (trial limits and the single trial token are not for production; check [pricing](https://www.mapbox.com/pricing)). Remove old `GOOGLE_MAPS_*` lines from the env files and delete those Google keys if any were created. Check the map on a real device; it has only been seen as a placeholder. Keep the Mapbox logo and attribution button visible (it also holds the telemetry opt-out). | ☐ |
| 24 | Trip migration on hosted Supabase | `20261204100000_trip_saved_and_monthly_summary.sql` needs the `pg_cron` extension. After `supabase db push`, check that the `wheelwise-monthly-summary` job exists (`select * from cron.job;`). | ☐ |
| 25 | Store declarations for location | Play Console: declare the location foreground service (usually with a demo video). App Store review notes: explain the `location` background mode. The app asks for "While using" location only. | ☐ |
| 26 | Test trips on real devices | Locked screen, background, swiped away, force-quit, permission refusals, distance against the odometer, battery use. Full list in `docs/decisions/trips.md`. | ☐ |

## Features that must ship before launch

| # | Item | Notes |
|---|---|---|
| 11 | Delete account | Store requirement (PLAN.md step 8). Play also needs an account deletion web URL. |
| 12 | Google + Apple sign-in | Built (PLAN.md step 9); needs items 8, 8a and 20-22 to work. On iOS, Apple requires Sign in with Apple next to Google. |
| 13 | Admin dashboard for support tickets | Decided 2026-12-03: tickets are read in a separate admin dashboard, built later. Until then, read `support_tickets` in the Supabase dashboard. |

## Stores and release

| # | Item | Notes | Status |
|---|---|---|---|
| 14 | Android release signing | Upload keystore, kept out of the repo; Play App Signing on. | ☐ |
| 15 | iOS signing | Apple Developer account, distribution certificate and profiles for the prod bundle ID. | ☐ |
| 16 | Privacy declarations | App Store privacy labels and Play Data safety (email, name, phone, city, photos, location in phase 2). Include what the Mapbox Maps SDK collects (its telemetry), and name Mapbox in the Privacy Policy. | ☐ |
| 17 | Permission texts | Review camera / photo library and location usage texts in `Info.plist` and Android. | ☐ |
| 18 | Phase 3 push | APNs key and Firebase service account in Supabase secrets (PLAN.md section 8). | ☐ |
| 19 | Final check | Prod flavor on real iOS and Android devices, light and dark, sign-up → verify → reset password with real emails. | ☐ |

## Google and Apple sign-in

Until these are done the buttons show a "not available" or "couldn't sign you in" message.

### Google (item 8)

1. Google Cloud project: set up the OAuth consent screen (app name, support email, Terms and Privacy URLs) and publish it.
2. Create OAuth client IDs: one **Web** client; **iOS** clients for `com.wheelwise.app` and `com.wheelwise.app.dev`; **Android** clients for both package names with every signing SHA-1 (debug, upload, Play app signing). The Android IDs are only registered with Google, never put in the app. A missing or wrong SHA-1 often looks like the user cancelling (nothing happens).
3. `.env.dev` / `.env.prod`: `GOOGLE_WEB_CLIENT_ID` and `GOOGLE_IOS_CLIENT_ID` (that flavor's iOS client).
4. `ios/Runner.xcodeproj`: set the Runner target's build setting `GOOGLE_REVERSED_CLIENT_ID` (now `google-sign-in-unconfigured`) to the reversed iOS client ID (`com.googleusercontent.apps.<id>`) in the three `-dev` and three `-prod` configurations, and in `Debug` / `Release` / `Profile`.
5. Supabase dashboard (each project) > Authentication > Providers > Google: enable it and list the Web and iOS client IDs under "Client IDs" (web first). Leave "Skip nonce check" **off**. A client secret is not needed for native sign-in.

### Apple (item 8a)

1. In the Apple Developer portal enable **Sign in with Apple** on both App IDs.
2. Add the entitlement to the Runner target: set the build setting `CODE_SIGN_ENTITLEMENTS` to `Runner/Runner.entitlements` (or add the capability in Xcode and keep one entitlements file). It is deliberately not set now: a free personal team can't sign an app that has it.
3. Supabase dashboard (each project) > Authentication > Providers > Apple: enable it and put the bundle ID in "Client IDs" (`com.wheelwise.app.dev` on dev, `com.wheelwise.app` on prod). No secret is needed for native sign-in.
4. If emails are ever sent to Apple "Hide My Email" users, register the sending domain with Apple's private email relay (after item 4).

| # | Item | Notes | Status |
|---|---|---|---|
| 20 | **Revoke Apple tokens on account deletion** | Not built; needs the Apple account. App Store review requires apps with Sign in with Apple to revoke the user's tokens when the account is deleted (Apple TN3194). `delete-account` currently only deletes the Supabase user. To build: create a Sign in with Apple key (`.p8`, Team ID, Key ID) as Supabase secrets; have the app re-authorize with Apple before deleting and send the `authorizationCode` to the function; the function exchanges it at `https://appleid.apple.com/auth/token` and calls `/auth/revoke`. **Must ship before the App Store release.** | ☐ |
| 21 | Consent for social accounts | Confirm that the notice "By continuing with Google or Apple, you agree to the Terms and Privacy Policy" is enough to record `accepted_terms_at` (it needs the real links, item 10). | ☐ |
| 22 | Test on real devices | Sign in with both providers on iOS and Android: new account, returning account, same email as an existing password account, cancel, delete account. | ☐ |

## Push notifications

Android only for now. Do this for dev first, then prod.

| # | Item | Notes | Status |
|---|---|---|---|
| 27 | Firebase project | Add Android apps `com.wheelwise.app.dev` and `com.wheelwise.app`. From each app's `google-services.json` copy into `.env.dev` / `.env.prod`: `project_info.project_id` → `FIREBASE_PROJECT_ID`, `project_info.project_number` → `FIREBASE_SENDER_ID`, `client[].api_key[].current_key` → `FIREBASE_ANDROID_API_KEY`, `client[].client_info.mobilesdk_app_id` → `FIREBASE_ANDROID_APP_ID` (use the entry matching the package name). Don't commit the file. Rebuild the app. | ☐ |
| 28 | Server secrets | Download a service-account key (Project settings > Service accounts). `supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat key.json)" SEND_PUSH_SECRET=<long random string>`. Delete the file afterwards; never commit it. | ☐ |
| 29 | Migration and function | `supabase db push` (needs `pg_net`), then `supabase functions deploy send-push`. | ☐ |
| 30 | Vault entries | In each project's SQL editor (data, not schema): `select vault.create_secret('https://<ref>.supabase.co/functions/v1/send-push', 'send_push_url');` and `select vault.create_secret('<same string as SEND_PUSH_SECRET>', 'send_push_secret');`. Until both exist nothing is sent. | ☐ |
| 31 | iOS push | Apple Developer account, APNs key uploaded to Firebase, push entitlement, iOS Firebase values and code to start Firebase on iOS. | ☐ |

## Android launch to-dos

Android only for the first release. Saved 2026-12-05.

| # | Item | Notes | Status |
|---|---|---|---|
| 32 | Google Play developer account | Bought; identity verification under review (2026-12-05). | ☐ |
| 33 | Closed testing | New personal accounts need at least 12 testers opted in for 14 days before applying for production access. Collect a few spares. Confirm the current rule in Play Console. | ☐ |
| 34 | Domain | Buy it, then: set up the support address and email sending (item 4), connect it to the website, update the contact address on the pages, and change `TERMS_URL`, `PRIVACY_URL`, `SUPPORT_EMAIL` in both env files. | ☐ |
| 35 | Website | Live at https://wheelwise.minhalnadeem.workers.dev (`/privacy`, `/terms`, `/delete-account`), Cloudflare direct upload. Source is in `../wheelwise-site`, outside this repo and not under version control. The contact address is a temporary personal one. | ☑ |
| 36 | Check links on a device | Terms and Privacy Policy open the website; Email us opens the email app. | ☐ |
| 37 | Prod Supabase project and `.env.prod` | Needed before an uploadable build. `.env.prod` still has a placeholder Supabase address; also add the Mapbox and Firebase values. | ☐ |
| 38 | Release build | Set up Android signing (item 14) and build the prod app bundle. Then register the release signing fingerprints for Google sign-in. | ☐ |
| 39 | Store listing | Description, icon, screenshots, Data safety answers (must match the Privacy Policy), location foreground service declaration, privacy and account deletion URLs. | ☐ |
| 40 | Mapbox payment method | Without one the account is a capped trial. Use separate dev and prod tokens. | ☐ |
