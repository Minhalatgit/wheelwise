# Decisions — `social-sign-in` branch

PLAN.md phase 1 step 9: Continue with Google and Sign in with Apple through Supabase Auth (native ID token, `signInWithIdToken`). Based on `bundle-id` (PR #11).

## Needs your review / action

| # | Item | Decision / what I did | What you need to do |
|---|---|---|---|
| 1 | Terms acceptance for social accounts (`TODO(decision)` in `auth_remote_data_source.dart`) | Social sign-in has no checkbox. The sign in screen says "By continuing with Google or Apple, you agree to the Terms and Privacy Policy" (with both links), and `profiles.accepted_terms_at` is set on social sign-in if empty. The time comes from the device. | Confirm, or ask for a blocking "accept terms" step for new social users. |
| 2 | Apple token revocation on account deletion | Not built (needs the Apple account). Recorded as `docs/PRODUCTION.md` item 20. | Build it before the App Store release. |
| 3 | SHA-256 written in the app (`core/utils/sha256.dart`) | The nonce must be hashed and `package:crypto` is not on the approved list. About 60 lines, tested against known values. | Say if you'd rather approve `crypto` and delete the file. |
| 4 | Apple entitlement not wired into the build | `ios/Runner/Runner.entitlements` exists but no configuration uses it, so a free personal team can still run the app on a device. Without it Apple sign-in fails and the app says it isn't available. | Do `docs/PRODUCTION.md` "Apple" step 2 once you have a paid account. |
| 5 | Nothing tried against Google or Apple | No client IDs or Apple account, so no real sign-in has happened. | `docs/PRODUCTION.md` items 8, 8a, 22. |

## Behaviour

- **Outcomes** are `SocialSignInResult { signedIn, cancelled, unavailable }`; real errors are failures. No new `Failure` types.
  - Cancel: nothing happens.
  - Unavailable (no client ID, no iOS URL scheme, missing entitlement or unsupported device, provider off in Supabase): "Google sign-in isn't available yet. Please use your email instead."
  - Rejected: "We couldn't sign you in with Google. Please try again."; offline and rate limits use the usual messages.
- Apple reports a missing entitlement as the generic `unknown` error, so every `unknown` Apple error shows "isn't available".
- Google reports some setup mistakes (e.g. wrong Android SHA-1) as `canceled`, which stays silent.
- **Buttons** are on Sign in only (as in the prototype); the first sign-in creates the account. The Apple button is iOS only, black in light mode and white in dark.
- The old "Coming soon" for Google is replaced.

## Nonce

- Provider gets SHA-256(raw); Supabase gets the raw value and compares.
- Apple: a new nonce per attempt. Google: `GoogleSignIn.initialize` takes the nonce and may run only once, so one nonce per app launch. Supabase's "Skip nonce check" stays off.

## Profiles

- The `handle_new_user` trigger creates the row. Google's metadata includes `full_name`; Apple's token has no name, so the app writes the name Apple returns (first authorization only) into an empty `profiles.full_name`. No migration.
- Filling in the profile is best effort: if it fails, the user is still signed in, and it is retried on their next social sign-in (Apple's name will not be sent again; they can type it in Edit profile).
- Home may load just before the name is written on a first Apple sign-in.
- Phone and city stay empty. Google's photo is not copied.
- Supabase links a social identity to an existing account with the same verified email. Apple "Hide My Email" gives a relay address, so it creates a separate account.

## Configuration

- Optional env keys `GOOGLE_WEB_CLIENT_ID`, `GOOGLE_IOS_CLIENT_ID`. Android needs the web ID; iOS needs the iOS ID (the web ID is passed too when set).
- iOS URL scheme: `Info.plist` registers `$(GOOGLE_REVERSED_CLIENT_ID)`, a build setting defaulting to the placeholder `google-sign-in-unconfigured`. Google's SDK ends the app if the scheme for the client ID is missing, so a small channel in `AppDelegate.swift` lets Dart check first.
- After getting the ID token the app signs out of the Google SDK, so the next sign-in can choose another account. Supabase keeps the session.
- `supabase/config.toml` is unchanged: providers stay off locally (the local instance was shared with another branch).
- `Package.resolved` (Swift Package Manager lock files, new with the Google SDK) are committed.

## Verification

- `fvm flutter analyze`: no issues. `fvm flutter test --exclude-tags integration`: 1089 passed.
- Auth remote data source integration tests against local Supabase: 17 passed (includes profile completion and a made-up ID token). Other integration files were not run, and the database was not reset.
- Dev flavor builds: Android debug APK and iOS simulator.
- On an iOS 'iPhone 18 Pro' simulator, with a temporary entry point (not committed): Google without a client ID, Google with an iOS client ID whose URL scheme is missing, and Apple without the entitlement all returned "unavailable" without crashing. Sign in screen checked in light and dark.
- Not verified: any real Google or Apple sign-in, anything on a physical device or Android device/emulator, tapping the buttons by hand, a signed (`--release`) iOS build.
