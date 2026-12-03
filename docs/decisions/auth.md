# Decisions — `auth` branch

Round 1, PLAN.md phase 1 step 1: email/password sign in, sign up, verify email and forgot password with 6-digit email codes, plus the app-level `AuthBloc` and router gating. Everything follows `AGENTS.md`, `docs/PLAN.md` and `docs/PATTERNS.md`; below are the choices those documents didn't settle.

## ⚠️ Needs your review / action

Owner decisions from 2026-12-03 are applied below. Prod-only steps moved to `docs/PRODUCTION.md`.

| # | Item | Decision / what I did | What you need to do |
|---|---|---|---|
| 1 | Email templates with the 6-digit code | **Dev:** the plain code templates in `supabase/templates/` (wired in `config.toml`; checked locally after a restart: the emails contain the code). **Prod:** branded templates in `supabase/templates/prod/`. | Paste `supabase/templates/*.html` into the **dev** dashboard (Auth > Email Templates). Prod is `docs/PRODUCTION.md` item 3. |
| 2 | Hosted email limits | **Decided:** custom SMTP later, when preparing prod (`docs/PRODUCTION.md` item 4). Rate limits now get their own message: new `RateLimitFailure` / `RateLimitException` in `core/error/`. `guardSupabase` maps HTTP 429 from Auth and Storage to it, and the message is "Too many attempts. Please wait a minute and try again." | Nothing. |
| 3 | Messages for rejected auth requests | **Approved:** auth screens show an action-specific message for `AuthenticationFailure` ("Incorrect email or password.", "That code is wrong or has expired.", …) via `features/auth/presentation/widgets/auth_failure_message.dart`; every other failure uses `localizedMessage`. Recorded as an exception in PATTERNS.md §2. | Nothing. |
| 4 | Signing up with an already-registered email | **Accepted:** hosted Supabase returns a fake success (privacy), so the user reaches Verify email and no code arrives. | Nothing. |
| 5 | Leaving forgot password after the code step | **Accepted:** the user stays signed in (the code proved they own the email). | Nothing. |
| 6 | Not tried on a device | Every screen is covered by widget tests in light and dark; nothing was run on a simulator. | Run the dev flavor once on iOS and Android (light + dark). |

## Domain

- **`AuthUser(id, email)`**: only what auth needs; name/phone/avatar belong to the profile feature.
- **`SignInResult { signedIn, emailNotConfirmed }`**: a right password on an unverified email is a normal outcome, not a failure. The `SignIn` use case then **sends a fresh sign-up code** (the first one may have expired) and the screen opens Verify email. If sending fails, the user can still tap Resend there.
- **`SignUp`** requires `acceptedTerms` (else `ValidationFailure(invalidInput)`; the form already checks it), trims name/email, and sends a blank phone as none.
- **`ResetPassword`** = update password, then sign out, so the user signs in again with the new password ("back to Sign in with a success snackbar"). A failed server sign-out still counts as success: Supabase always clears the session on the device first.
- Use cases: `WatchAuthUser` (the `StreamUseCase`), `SignIn`, `SignUp`, `VerifyEmail`, `ResendSignUpCode`, `SendPasswordResetCode`, `VerifyPasswordResetCode`, `ResetPassword`, `SignOut` (ready for Profile's Log out; its UI is not in this branch).

## Data

- **Sign-up metadata** is exactly `full_name`, `phone` (only when given) and `accepted_terms` (`"true"`), as the `handle_new_user` trigger reads them. Verified in the integration tests by reading the created `profiles` row.
- **Codes**: sign-up codes are checked with `verifyOTP(type: email)`, reset codes with `verifyOTP(type: recovery)`, resend with `resend(type: signup)`, reset email with `resetPasswordForEmail`.
- **`email_not_confirmed`** is recognised by Supabase's error code in the data source, which returns `false` from `signIn` instead of throwing.
- **Rate limits (HTTP 429) → `RateLimitException`** in the shared `guardSupabase`, so users aren't told their password or code is wrong when they only have to wait (see review item 2).
- **Auth stream errors** (e.g. a token refresh that fails offline) are logged and skipped in the repository; they don't change who is signed in.
- **`AuthUserModel`** reads `id` and `email` from Supabase's `User.toJson()`; fixture `test/fixtures/auth_user.json`.

## Presentation

- **`AuthBloc`** (app root, one instance): `AuthInitial` → `AuthAuthenticated(user)` / `AuthUnauthenticated`, from the auth stream (`emit.forEach`, `restartable`). `AuthSignOutRequested` is there for Profile; a failure while still signed in becomes `AuthSignOutFailure(user, failure)` (counts as signed in).
- **One Bloc per screen/flow**: `SignInBloc`, `SignUpBloc`, `VerifyEmailBloc`, `ForgotPasswordBloc` (the three steps are one flow; every state carries `step` and `email`). Submits and resends use `droppable()`.
- **Shared widgets in `features/auth/presentation/widgets/`**: `OtpCodeField` (6 digits, auto-submits on the sixth, one-time-code autofill), `ResendCodeButton` (60-second countdown; restarts on tap), `EmailField`, `PasswordField` (show/hide, 8-char minimum for new passwords, same as `config.toml`), `AuthHeader`.
- **Terms checkbox**: one label "I agree to the Terms and Privacy Policy" with separate "Terms" and "Privacy Policy" links below it (both show "Coming soon"). Building the sentence from linked pieces would mean concatenating translated fragments.
- **Continue with Google** shows "Coming soon" (bundle ID TBD).
- **Phone** is optional; when given it must look like a phone number (digits, spaces, `-`, optional leading `+`, at least 7). Max lengths follow the DB: name 100, phone 20.
- **Passwords never reach logs**: events and params that carry a password turn off Equatable's `toString` (the dev Bloc observer logs transitions).
- **Snackbars**: verify success ("Email verified. Welcome to Wheelwise!"), code resent, reset done (shown on Sign in).

## Routing

- `AppRouter.create(authBloc:)` adds `redirect` and `refreshListenable: GoRouterRefreshStream(authBloc.stream)`. The redirect is `AppRouter.authRedirect(state, location)` (unit-tested):
  - auth state not known yet → stay (the first value arrives right after start; no splash route);
  - signed out → only Sign in, Sign up, Verify email, Forgot password; everything else → Sign in;
  - signed in → auth routes → Home, **except Forgot password** (the reset code signs the user in before step 3).
- **Forgot password is opened with `go`, not `push`**: go_router's top-level redirect only sees the bottom route of the stack, so a pushed Forgot password would be closed the moment the reset code signs in. Its back button and Android back are handled by the page (code step → email step, otherwise → Sign in).
- Sign up is pushed from Sign in; Verify email replaces Sign up (back returns to Sign in). The email travels as a query parameter (`AppRouteParams.email`, added), so Verify email without one redirects to Sign in.
- `bootstrap.dart` creates the `AuthBloc`, subscribes it and passes it to both the router and `App`, which provides it with `BlocProvider.value` next to `ThemeBloc`.

## Files outside `features/auth/`

`app/app.dart`, `app/bootstrap.dart`, `app/router/app_router.dart` (imports, `AppRouteParams.email`, redirect + refresh wiring, `_authRoutes()`), `core/di/injection.dart` (`_initAuth()` only), `lib/l10n/app_en.arb` (one `auth*` block), `supabase/config.toml` + `supabase/templates/` (incl. `prod/`), `core/error/` + `core/utils/failure_message.dart` (`RateLimitFailure`), `docs/PRODUCTION.md` (new), AGENTS.md + PATTERNS.md (rate-limit failure, auth message exception), `test/app/router/app_router_test.dart` (passes a signed-in mock `AuthBloc`), new `test/app/router/auth_redirect_test.dart`, `test/helpers/mocks/auth_mocks.dart`, `test/fixtures/auth_user.json`.

## Verification

- `dart format .` clean; `fvm flutter analyze`: no issues.
- `fvm flutter test --exclude-tags integration`: 274 passed (110 before this branch).
- `fvm flutter test --tags integration` against local Supabase: 25 passed (12 schema + 13 auth data source: sign-up metadata → profile, unverified sign-in, code verification, wrong codes, resend, duplicate email, wrong password, sign-out, full password reset, unknown email on reset).
- After restarting local Supabase with this branch's `config.toml`, the verification and reset emails in Mailpit contain the 6-digit code and all 25 integration tests pass. (The tests fall back to the admin API's `generateLink` code if an email has no code.)
