# Decisions — `profile` branch

Round 2: PLAN.md phase 1 step 2 (Profile tab, Edit profile with avatar, Appearance sheet, Log out) plus Delete account from step 8. Everything follows `AGENTS.md`, `docs/PLAN.md` and `docs/PATTERNS.md`; below are the choices those documents didn't settle.

## ⚠️ Needs your review / action

| # | Item | What I did | What you need to do |
|---|---|---|---|
| 1 | **Schema bug: deleting a user who has vehicles fails** | The cascade from `auth.users` runs as `supabase_auth_admin`. The `vehicles_reassign_default` delete trigger (security invoker) then fails with `permission denied for table vehicles`, and the auth server answers "Database error deleting user". (A Supabase dashboard delete would fail the same way.) I did **not** add a migration. The `delete-account` function deletes the user's vehicles as the service role first, then deletes the auth user, so it works today. Marked `TODO(decision)` in the function. | Decide on a migration (recommended: make `vehicles_reassign_default` `security definer`, or skip the reassign when the owner no longer exists). After that, the vehicles step in the function can go. The vehicles branch should know about this. |
| 2 | Notifications row left out | No Notifications route exists yet (`_notificationRoutes()` is empty), so the row and its unread badge are not shown. | The notifications branch adds the row to `ProfilePage` (Account section, under Edit profile) with `context.pushNamed(AppRouteNames.notifications)`. |
| 3 | App version without a package | `package_info_plus` isn't in PLAN.md §5, so the version is the constant `AppInfo.version` in `lib/app/config/app_info.dart`, passed to `ProfilePage` by the route builder. A test fails if it differs from `version:` in `pubspec.yaml`. `TODO(decision)` in the file. | Fine as is, or approve `package_info_plus` to read it from the platform (also gives the build number). |
| 4 | `guardSupabase` extended (core) | It didn't handle Edge Function errors. Now: `FunctionsFetchException` → `NetworkException`; `FunctionException` 401 / 403 / 404 / 429 / other → `AuthenticationException` / `PermissionException` / `NotFoundException` / `RateLimitException` / `ServerException`. Tests added. | Nothing, unless you object to the mapping. |
| 5 | Edge Function JWT check | `verify_jwt = false` for `delete-account` in `config.toml`; the function verifies the caller with `auth.getUser(token)` (works with both legacy and asymmetric signing keys). | Deploy step is in `docs/PRODUCTION.md` item 7. |
| 6 | Integration test for Delete account needs the function served | Local `supabase start` serves functions from the folder it was started in. The account integration test needs `supabase functions serve delete-account` (or a restart of local Supabase from a checkout that has the function). It passed that way here. | After merging, restart local Supabase from the main checkout once (or run `functions serve`) before running integration tests. |
| 7 | Log out has no confirmation | Neither the prototype nor PLAN.md shows one, so Log out signs out right away (`AuthSignOutRequested` on the app-root `AuthBloc`). A failure shows a snackbar. | Say if you want a confirm dialog. |
| 8 | Not tried on a device | Every screen is covered by widget tests in light and dark; nothing was run on a simulator. | Run the dev flavor once (Profile, Edit profile with camera and gallery, Appearance, Log out, Delete account). |

## Feature layout

- **Two features**: `features/profile/` (Profile tab, Edit profile) and `features/account/` (Delete account), matching the foundation's `_initProfile()` / `_profileRoutes()` and `_initAccount()` / `_accountRoutes()`. They share nothing at the data level.
- ARB keys: one `profile…` block and one `account…` block at the end of `app_en.arb`. Mocks: `test/helpers/mocks/profile_mocks.dart`, `test/helpers/mocks/account_mocks.dart`. Fixture: `test/fixtures/profile.json`.
- The Appearance sheet lives in `profile/presentation/widgets/` and talks to the existing app-root `ThemeBloc` from the widget. No Bloc depends on another Bloc: Log out and Appearance dispatch to the app-root Blocs from the page.

## Profile tab

- `ProfileBloc` + `GetProfile`. States per PATTERNS §3.1, with `ProfileLoaded` (sealed parent of `ProfileLoadSuccess` and `ProfileRefreshFailure`) so a failed refresh keeps the shown profile and shows a snackbar.
- **The menu stays usable when the profile fails to load**: the header card shows `ErrorView` + Retry, but Log out, Delete account, Appearance, FAQs and Support still work. A full-screen `ErrorView` would have trapped a user who can't load their profile.
- Layout follows the prototype: header card (avatar, name, email, "Edit"; tapping opens Edit profile), **Account** (Edit profile, Appearance with the current mode), **Help** (FAQs, Contact support), a card with Log out and Delete account (error color), then "Wheelwise v0.1.0". Trip tracking and Chat with assistant are hidden (widget test checks it).
- After Edit profile pops with `true`, the page sends `ProfileRefreshed` (PATTERNS §3.3). Pull-to-refresh does the same.
- The page also shows a snackbar for `AuthSignOutFailure` and for `ThemeUpdateFailure` (nobody showed those before).
- **Avatar**: signed URL photo (`Image.network` with `errorBuilder`), else initials (first letters of the first and last words), else a person icon. Colors: `secondaryContainer` / `onSecondaryContainer`. It is one semantic node, "Profile photo".
- An empty name shows "No name yet".

## Edit profile

- `EditProfileBloc` (`GetProfile`, `UpdateProfile`, `PickImage`) loads the profile itself on open, so the route works without data passed in. States per PATTERNS §3.2; every editing state carries the pending photo change (`newAvatar` or `avatarRemoved`). Submit and pick are `droppable()`; submit is ignored after success.
- Photo: Add / Change photo opens `showImageSourceSheet`; the picked image is previewed with `Image.memory` and uploaded only on Save. "Remove photo" appears when a photo is shown; removing a photo picked in this session just drops it.
- Fields: full name (required, max 100), email (read-only, with a lock icon and helper text), phone (optional, same pattern as sign-up, max 20), city (optional, max 60). Inputs are capped with `LengthLimitingTextInputFormatter`.
- `UpdateProfile` trims, saves blank phone/city as `null`, and rejects an empty name or over-long values (counted in code points like Postgres) with `ValidationFailure(invalidInput)` before calling the backend.

## Data

- **Email** isn't a `profiles` column, so `ProfileModel.fromJson(row, email:)` takes it from the signed-in auth user.
- **Avatar path** follows PATTERNS §7 literally: `avatars/<uid>/avatar.jpg`, `upsert: true`, with the real MIME type as content type (a PNG keeps the `.jpg` name; harmless). The DB stores the path; the repository adds a 1-hour signed URL. If signing fails, the profile still loads and shows initials (logged).
- Save with a new photo: upload, then update the row. If the update fails, the uploaded file stays (it is the user's own fixed path and is overwritten next time, or deleted with the account).
- Remove photo: update `avatar_path = null` first, then delete every file in the user's `avatars` folder (best-effort, logged on failure).
- `ProfileUpdateModel` writes `avatar_path` only when the photo changes, so a plain save never touches it.

## Delete account

- Screen per the prototype: warning icon, "Delete your account?", what gets removed (profile, photo and vehicles; fuel and expense entries with receipts; trip history, oil changes and support messages; no counts, since that would need the vehicles feature), "This can't be undone.", **type DELETE to confirm** (form validation, trimmed, case-sensitive; the word itself is the ARB key `accountDeleteConfirmWord`), a red "Delete account permanently" button and Cancel. Back and Cancel are disabled while deleting.
- `DeleteAccountBloc` + `DeleteAccount` (NoParams). On success a snackbar "Your account has been deleted." stays visible while the router moves to Sign in.
- `AccountRemoteDataSource` calls `functions.invoke('delete-account')` inside `guardSupabase`, then `auth.signOut(scope: local)`. Supabase removes the session on the device before it calls the server, so the auth stream emits `signedOut` (and the router redirects) even though the server call fails for a deleted user.
- **Edge Function `supabase/functions/delete-account/`** (Deno, `npm:@supabase/supabase-js@2`): POST only (405 otherwise); 401 without a valid user token; empties `<uid>/` in `avatars`, `receipts` and `support-attachments` (paged, recursive); deletes the user's vehicles (review item 1); `auth.admin.deleteUser`; the rest cascades. Storage goes first so a failure leaves a working account the user can retry with. Service-role key only from the function environment.

## Files touched outside the feature folders

- `lib/core/error/supabase_guard.dart` + its test (Edge Function errors, review item 4).
- `lib/core/di/injection.dart`: imports, `_initProfile()`, `_initAccount()`.
- `lib/app/router/app_router.dart`: imports, the Profile tab builder, `_profileRoutes()`, `_accountRoutes()`.
- `lib/app/config/app_info.dart` (new) + `test/app/config/app_info_test.dart`.
- `lib/l10n/app_en.arb`: `profile…` and `account…` blocks.
- `test/app/router/app_router_test.dart`: registers a mock `ProfileBloc` in get_it, provides the `AuthBloc`, checks the Profile tab shows `ProfilePage`.
- `supabase/functions/delete-account/` (new), `supabase/config.toml` (`[functions.delete-account]`).
- `docs/PRODUCTION.md` item 7.
- `test/helpers/mocks/profile_mocks.dart`, `test/helpers/mocks/account_mocks.dart`, `test/fixtures/profile.json` (new).

## Verification

- `dart format .` applied; `fvm flutter analyze`: no issues.
- `fvm flutter test --exclude-tags integration`: 530 passed (274 before this branch).
- `fvm flutter test --tags integration` against the shared local Supabase (no `db reset`), with `supabase functions serve delete-account` running: 61 passed (27 before). New: profile read with email, updates, clearing, length limits, avatar upload / replace / signed URL / delete, disallowed file type, signed-out errors. RLS: other users can't read or update a profile, or read or overwrite an avatar. Delete account: removes the auth user, the profile, vehicles, fuel, expenses, oil changes, support tickets, notifications and files in all three buckets, signs out on the device, leaves other users alone, and rejects signed-out callers.
- Pages are tested in light and dark in widget tests. Not run on a simulator.
