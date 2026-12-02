# Decisions — `foundation` branch

Round 0. Shared base every feature branch builds on. Everything in this branch follows `docs/PLAN.md` and `docs/PATTERNS.md`; below are the choices those documents didn't settle.

## ⚠️ Needs your review / action

| # | Item | What I did | What you need to do |
|---|---|---|---|
| 1 | **Docker is not installed** on this Mac | Migrations and `test/integration/schema_rls_test.dart` are written but **have not been run**. Unit/widget tests (110) pass. | Install Docker Desktop or OrbStack, then `supabase start` → `supabase db reset` → run the integration tests (env vars in `test/helpers/supabase_test_user.dart`). I'll fix anything that fails. |
| 2 | Hosted Supabase auth settings | Set **8-char minimum password** and **email confirmations on** in `supabase/config.toml`. That file only configures local Supabase. | Set the same two settings in the dashboard of the dev and prod projects. |
| 3 | Trips and the odometer | The odometer trigger runs for fuel entries, expenses and oil changes only, not trips. Adding trip distance to the odometer could make a later real reading look "too low" and block it. | Decide in phase 2 (trips branch). Recommended: trips don't change the odometer; only real readings do. |
| 4 | Deleting an oil change | The DB doesn't delete the linked Service expense. | The oil-change branch will decide (recommended: delete both together via the app, with one confirmation). |
| 5 | App font | The prototype uses Inter; the app uses the platform font. Bundling Inter means adding font files to the repo. | Say if you want Inter bundled (no package needed, just font assets). |
| 6 | "No internet" detection for database calls | PostgREST throws `package:http`'s `ClientException`, which `supabase_flutter` doesn't export. I recognise it by its text (`ClientException…`) so users see "No connection" instead of "Something unexpected". | Fine as is. The cleaner alternative is adding `http` as a direct dependency (needs your OK). |
| 7 | FAQ content | `supabase/seed.sql` has 5 sample FAQs. Seed data is local only. | Real FAQ text for prod is needed before launch (added through a migration). |

## Database (`supabase/migrations/`)

- **Whole v1 schema in 6 migrations**: profiles, vehicles, fuel / expenses / oil changes, trips, notifications / FAQs / support / device tokens, storage. RLS and policies are in the same migration as each table.
- **Every user table**: `user_id default auth.uid()`, so the app never sends `user_id`. Child rows (fuel, expenses, oil changes, trips) are also checked with `owns_vehicle(vehicle_id)` in RLS, so a row can't be attached to someone else's vehicle.
- **Enumerations are `text` + `check`**, not Postgres enum types: easier to add a value later. Values: vehicle `car|bike`, fuel `petrol|diesel|cng|hybrid`, expense categories `service|repair|car_wash|parking|toll|insurance|tyres|other`, support topics `trip_tracking|fuel_or_expenses|account|other`.
- **Default vehicle rules live in the database** (triggers): the first vehicle becomes the default; setting `is_default = true` on one clears the others; deleting the default makes the most recently added remaining vehicle the default. The app only ever sets `is_default = true`.
- **Odometer**: a trigger raises `vehicles.odometer_km` to the highest reading from fuel entries, expenses and oil changes. It never lowers it.
- **`log_oil_change(...)`** writes the oil change and, if the cost is above 0, a Service expense (note = oil description) in one transaction. Runs as the caller, so RLS applies.
- **`profiles.avatar_path`** (not `avatar_url` as in PLAN.md): the DB stores the storage path; the app makes signed URLs (PATTERNS.md §7).
- **Notifications store `type` + `payload` only**, no title/body: the database must not produce user-facing text, the app renders it in the user's language. Types: `welcome`, `oil_change_due`, `trip_saved`, `monthly_summary`, `fuel_average_improved`. The welcome notification is created by a trigger when the profile is created. No insert policy: notifications come from the database only.
- **Sign-up metadata** read by the profile trigger: `full_name`, `phone`, `accepted_terms` (`"true"` → `accepted_terms_at = now()`). The auth branch must send these keys.
- **Text length limits**: name 100, phone 20, city 60, make/model 50, registration 20, station 80, oil description 80, note 500, support message 2000, trip place names 120.
- **Money** `numeric(12,2)`, litres `numeric(8,2)`, price per litre `numeric(10,2)`, km `integer`, trip distance in metres and duration in seconds.
- **Storage**: private buckets `avatars` (5 MB), `receipts` and `support-attachments` (10 MB), images only (jpeg, png, webp, heic). Files go under `<uid>/`; policies allow users only their own folder.
- **Realtime** is enabled for `vehicles` (PATTERNS.md §9).
- `device_tokens` exists now for phase 3 push (unique per user + token).

## App code

- **`image_picker` added** in this branch, because `core/media/` uses it (approved in PLAN.md §5). iOS camera and photo-library usage texts added to `Info.plist` (English; iOS localizes these separately with `InfoPlist.strings` when more languages come).
- **`core/media/`** follows the feature layout: `domain/{entities,repositories,usecases}`, `data/{models,datasources,repositories}`. Images are picked at max 1600 px wide, quality 80. Cancel → `Success(null)`. Access denied → `PermissionFailure`.
- **Error helpers**: `guardSupabase` (data sources), `guardResult` (repositories), `AppException.toFailure()`. Unknown exceptions become `UnexpectedFailure` and are logged; `Error`s (bugs) are not caught.
- **`ValidationFailure(reason, limit:)`** with `ValidationReason { invalidInput, odometerBelowPrevious }`, as approved.
- **Theme from the prototype**: ink `#14181C` is `primary` (black buttons, white text), green `#1E7A4C` is `secondary` (accent), page `#F5F6F4`, cards white, error `#B42318`, warning amber. Dark palette derived with the same roles. Component themes: 52 px buttons with 14 px corners, 16 px card corners, 12 px input corners, floating snackbars. A test checks text contrast in both modes.
- **`StatusColors`** gained `successContainer` and `warningContainer` (the prototype's pale green and amber card backgrounds).
- **`AppSpacing`** theme extension: `xs 4, sm 8, md 16, lg 24, xl 32` via `context.spacing`.
- **Navigation**: bottom bar with **Home, Garage, Profile**. Trips stays hidden until phase 2. Garage and Profile show a placeholder page until their branches land.
- **Route constants for every v1 route** in `AppRoutes` / `AppRouteNames`. Full-screen routes are top-level (above the bottom bar). Each feature adds routes only inside its own `_xRoutes()` function.
- **DI**: one empty `_initX()` per feature in `injection.dart`.
- **Strings**: common words (`commonSave`, `commonCancel`, `commonDelete`, `commonRetry`, `commonComingSoon`), number formats (`amountRupees` → "Rs 4,500", `distanceKm` → "12,340 km", `volumeLitres` → "32.5 L", `fuelEconomyKmPerLitre` → "14.2 km/L"), nav labels, image source and month switcher texts.
- **Dates**: `AppDateFormat.day/month/time` and `DateOnly` (for Postgres `date` columns) in `core/utils/date_format.dart`.
- **Tests**: feature mocks go in `test/helpers/mocks/<feature>_mocks.dart`. Integration tests use `createSignedInTestUser()`, which makes a fresh confirmed user per test. The schema test is in `test/integration/` because it covers the database, not one data source.

## Verification

- `fvm flutter analyze`: no issues.
- `fvm flutter test --exclude-tags integration`: 110 passed.
- `fvm flutter test --tags integration`: 12 skipped (no local Supabase; see item 1).
- Not run on a simulator yet. The only visible change is the bottom bar, the new colors and placeholder tabs.
