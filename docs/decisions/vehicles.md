# Decisions — `vehicles` branch

Round 2, PLAN.md phase 1 step 3 (feature rows 3 and 4): the Garage tab, the add / edit vehicle form, and the default vehicle. Everything follows `AGENTS.md`, `docs/PLAN.md` and `docs/PATTERNS.md`; below are the choices those documents didn't settle.

## ⚠️ Needs your review / action

| # | Item | What I did | What you need to do |
|---|---|---|---|
| 1 | Lowering the odometer when editing | The edit form accepts any reading from 0 to 9,999,999 km, also one lower than the saved value, so a typo (100,000 instead of 10,000) can be fixed. The fuel / expense / oil change features check new readings against the vehicle's odometer, so a lowered value only makes those checks looser. `TODO(decision)` in `vehicle_form.dart`. | Say if editing should refuse a lower reading (one `ValidationReason` + message). |
| 2 | Limits I picked | Year 1950 to next year (DB allows up to 2100); odometer 0–9,999,999 km; oil interval 100–50,000 km; make / model 50 and registration 20 characters (DB limits; counted in code points like Postgres). Registration has no format check (plates vary by city and type). | Confirm or adjust. |
| 3 | Realtime: reload on change instead of `.stream()` | PATTERNS.md §9 names `.stream(primaryKey: ['id'])`. The integration test showed it gives wrong lists: an insert made just before subscribing also arrives as a Realtime event, so `.stream()` holds that row twice, and a later update fixes only one copy (the Garage showed **two** default vehicles; a delete can leave a ghost row). `watchVehicles()` now subscribes to `postgres_changes` on `vehicles` (RLS applies) and **reloads the whole list with a normal query** after each change (200 ms debounce, so the trigger updates of one write cause one reload), on join and on re-join. This also picks up what the triggers do to the other rows. Garage relies on this stream: no manual reload after delete / set default / save; pull-to-refresh restarts the subscription. | Approve the deviation (and update PATTERNS.md §9 wording), or say if you prefer something else. Check once on a device against the hosted dev project that Realtime is enabled there. |
| 4 | Oil reminder columns | `oil_notify_before_km`, `oil_time_reminder`, `oil_time_interval_months` are not on the `Vehicle` entity or the form; the form never sends them, so their defaults stay. | Oil change branch adds them (entity + model + its own update). |
| 5 | Not tried on a device | Pages are covered by widget tests in light and dark; nothing was run on a simulator. | Run the dev flavor once (Garage → add → edit → set default → delete). |

## Domain

- **`Vehicle`** (id, type, make, model, year, registrationNo, fuelType, odometerKm, oilIntervalKm, isDefault, createdAt). **`VehicleType { car, bike }`** carries `defaultOilIntervalKm` (3,000 / 1,000). **`FuelType { petrol, diesel, cng, hybrid }`**, matching the DB checks.
- **`VehicleDetails`** is what the form sends (add and edit), with `trimmed()`, `isValid` and the limits as constants used by both the form and the use cases. `makeDefault` = "Use as default vehicle".
- **Repository streams carry `Result`**: `watchVehicles()` returns `Stream<Result<List<Vehicle>>>`, so a load / Realtime failure reaches the Bloc as an `Err` value (shown as `ErrorView` or a snackbar) and no exception crosses into the domain.
- Use cases: `WatchVehicles`, **`WatchDefaultVehicle`** (both `StreamUseCase`), `GetVehicle`, `AddVehicle`, `UpdateVehicle`, `DeleteVehicle`, `SetDefaultVehicle`. Add / Update trim the text and return `ValidationFailure(invalidInput)` for out-of-limit values without calling the backend.
- **`WatchDefaultVehicle`** emits the vehicle marked default, `null` when there are no vehicles, and failures as `Err`. A list with vehicles but none marked default (only possible mid-change) is skipped, so Home etc. never flash "no vehicle"; the data source reloads committed rows, so this is a safety net. Equal values are skipped (`distinct`). It is not used by any screen yet; Home, fuel, expenses and oil change will subscribe to it (`emit.forEach`, `restartable`).
- Only `WatchDefaultVehicle` is exposed for the default vehicle (no one-shot `GetDefaultVehicle`): a stream's `first` gives the one-shot value.

## Data

- **The app only ever sends `is_default = true`** (insert with the switch on, update with the switch on, set default). It never sends `false`; the triggers clear the others, make the first vehicle the default and reassign it on delete. Insert / update payloads (`VehicleDetailsModel`) never contain `id`, `user_id` or `created_at`.
- **Realtime** (review item 3): one channel per subscription (unique topic), `postgres_changes` on `vehicles` as a change signal only; each change reloads `select … order by created_at, id` (both `ascending: true`). Loads run one after another so results arrive in order. A channel error or timeout is emitted as `NetworkException`; a failed load as its `guardSupabase` exception. The stream stays open after an error and recovers with the next successful load. Cancelling removes the channel.
- **Not found / RLS on writes**: update and get use `.single()` (`PGRST116` → `NotFoundException`); delete and set default `select('id')` the affected rows and throw `NotFoundException` when none matched, so a vehicle of another user (hidden by RLS) gives a clear failure instead of a silent no-op.
- Unknown `type` / `fuel_type` values from the DB throw `FormatException` (→ `UnexpectedFailure`); there is no sensible fallback.

## Presentation

- **`VehiclesBloc`** (Garage): `VehiclesRequested` / `VehiclesRefreshed` share one `restartable` handler (sealed `VehiclesSubscriptionEvent`), so a refresh replaces the subscription. Refresh keeps the list on screen. `DefaultVehicleSelected` and `VehicleDeleted` are `droppable`; tapping the vehicle that already is the default does nothing. States: `VehiclesInitial`, `VehiclesLoadInProgress`, `VehiclesLoadFailure`, and the sealed `VehiclesLoaded` (`VehiclesLoadSuccess`, `VehiclesActionFailure`, `DefaultVehicleChangeSuccess`, `VehicleDeleteSuccess`). A stream failure while a list is shown becomes `VehiclesActionFailure` (snackbar, list kept).
- **Garage tab** (`VehiclesPage`, title "My vehicles"): hint "Tap a vehicle to make it your default vehicle.", cards with type icon, make + model, year · registration, odometer, fuel type, type, a "Default" badge (and accent border), Edit and Delete. Empty state "Add your first vehicle…" with Add vehicle; an extended "Add vehicle" button otherwise. Snackbars: "{name} is now your default vehicle.", "Vehicle deleted", failures.
- **Delete** (card or form app bar) asks first: "Delete Toyota Corolla?" / "Its fuel entries, expenses, oil changes and trips will be deleted too. This can't be undone." (the DB cascades).
- **`VehicleFormBloc`** follows PATTERNS.md §3.2. Every post-load state carries the vehicle (null when adding), so the app bar knows add vs edit; `VehicleFormLoadFailure` carries the id for Retry. Save and Delete are `droppable` and ignored while busy or after success. Saved → "Vehicle added" / "Changes saved" + `pop(true)`; deleted → "Vehicle deleted" + `pop(true)`.
- **Form**: Car / Bike segmented button (default Car), make, model, year, registration (upper-case keyboard), odometer (km), fuel chips (default Petrol), oil change interval (km), "Use as default vehicle" switch. Number fields accept digits only.
- **Oil interval pre-fill**: starts at the type's suggestion and follows the type until the user types in the field. When editing, a saved value that differs from the type's suggestion counts as the user's own and is kept.
- **Default switch**: off by default when adding (the DB still makes the first vehicle the default). When editing the vehicle that already is the default it is on and disabled, with "This is your default vehicle. To change it, tap another vehicle in your garage."
- Returning from the form doesn't dispatch `VehiclesRefreshed`: Realtime delivers the change (review item 3).

## Files touched outside `features/vehicles/`

- `lib/app/router/app_router.dart`: imports, Garage tab placeholder → `VehiclesPage`, `_vehicleRoutes()`.
- `lib/core/di/injection.dart`: imports + `_initVehicles()`.
- `lib/l10n/app_en.arb`: one block of `vehicle…` keys at the end.
- `test/app/router/app_router_test.dart`: registers a mock `VehiclesBloc` in get_it for the Garage tab and expects `VehiclesPage` instead of the placeholder.
- New: `test/helpers/mocks/vehicles_mocks.dart`, `test/fixtures/vehicle.json`, `test/fixtures/vehicle_details.json`, `test/features/vehicles/vehicle_test_data.dart` (shared sample vehicles).

## Schema

No migration needed. The foundation's `vehicles` table, checks, triggers, RLS and Realtime publication cover everything.

## Verification

- `dart format .` applied; `fvm flutter analyze`: no issues.
- `fvm flutter test --exclude-tags integration`: 523 passed (153 in `test/features/vehicles/`, plus the updated router test).
- `fvm flutter test --tags integration` against the shared local Supabase: 55 passed (15 new: add / read every field and fuel type, first vehicle becomes the default, "use as default" on add, update keeps the default, set default, deleting the default reassigns it, list order, empty list, live updates through Realtime for insert / set default / update / delete, DB check rejection, signed-out add; RLS: another user can't read, update, set default or delete my vehicle, and their live stream never shows my rows).
- The machine was heavily loaded by parallel work during one run, and the first test of each integration file (including the foundation's schema test) timed out at sign-up; a rerun with normal load passed everything.
- Pages tested in light and dark in widget tests. Not run on a simulator.
