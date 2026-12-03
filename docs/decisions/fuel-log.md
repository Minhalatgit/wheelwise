# Decisions — `fuel-log` branch

PLAN.md phase 1 step 4: Fuel log, add / edit / delete fuel entry, fuel average. Below are the choices `AGENTS.md`, `docs/PLAN.md` and `docs/PATTERNS.md` didn't settle.

## Needs your review / action

| # | Item | Decision / what I did | What you need to do |
|---|---|---|---|
| 1 | Way into the Fuel log | Nothing linked to `/fuel` yet, so I added one **"Fuel log" button on the placeholder Home page** (`TODO(decision)` there). | Confirm. The dashboard (step 7) replaces it. The Expenses branch may add its own button in the same place: keep both. |
| 2 | Odometer rule | A reading can't be lower than any fill-up from an **earlier day**. A new entry dated **today** also can't be lower than the **vehicle's odometer**; older dates may be, so history can be back-filled. Editing checks only when the reading or date changed, and only against earlier fill-ups. | Confirm. |
| 3 | No upper bound on back-dated readings | An older entry with a reading higher than a later one is accepted. It raises the vehicle's odometer (database trigger) and can distort the average. | Say if you want it rejected (needs a new `ValidationReason`). |
| 4 | Deleting or lowering an entry | The vehicle's odometer is **not** lowered (the trigger only raises it). A typo is fixed in the vehicle form. | Confirm. |
| 5 | Vehicle chip | The prototype's chip has a drop-down. Here it only **shows** the vehicle; the default vehicle is changed in Garage (Home's Switch comes with step 7). | Say if fuel screens need their own switcher. |
| 6 | Average with a forgotten fill-up | The app can't detect a missed entry; that stretch then reads too high. | Nothing for v1. |
| 7 | Not tried on a device | Screens are covered by widget tests in light and dark; nothing was run on a simulator. | Run the dev flavor once (Home → Fuel log → add → edit → delete). |

## Fuel average

- `CalculateFuelAverage`: between two consecutive full tanks, km = odometer difference, litres = everything filled after the first up to and including the second (partial fills count). Entries are ordered by odometer.
- A stretch belongs to the **month of the full tank that ends it**; it may start in an earlier month. The month's average is total km / total litres of its stretches. Without one, the card shows "—".
- `GetFuelMonthSummary` loads all the vehicle's entries up to the end of the month (newest first, so the API's 1000-row limit could only cut very old history) and returns the month's entries, litres, spend and average. No values are stored.

## Entries and form

- Limits: litres 0.01–1,000, price per litre 0.01–100,000 (two decimals), odometer 0–9,999,999 km, station 80 characters. Total = litres × price, rounded to two decimals, stored in `total_amount`.
- Date defaults to today; the picker doesn't allow future dates. "Full tank" is on by default. The odometer field is not pre-filled; a helper shows the vehicle's current reading.
- A new entry is for the default vehicle; an edited entry stays with its vehicle.
- Amounts show whole rupees and litres one decimal (the shared formats); price per litre keeps its decimals. Entries that didn't fill the tank are marked "Partial fill".

## Screens

- The Fuel log shows the **default vehicle** and reloads when it changes. One `restartable` handler covers load, refresh and month change; a failed refresh keeps the list and shows a snackbar.
- Without vehicles: "Add your first vehicle" (no month switcher).

## Shared files

- `MonthSwitcher` **already existed** in `core/widgets/` (foundation), so it was reused unchanged; no conflict expected from it.
- Small additions to `injection.dart` (`_initFuel`), `app_router.dart` (`_fuelRoutes` + imports), `app_en.arb` (one `fuel…` block at the end), the Home placeholder, and their tests. Conflicts with the Expenses branch are likely in the imports, the end of the ARB file, the Home page and `app_router_test.dart`: keep both sides.

## Schema and packages

No migration and no new package.

## Verification

- `dart format .` applied; `fvm flutter analyze`: no issues.
- `fvm flutter test --exclude-tags integration`: 775 passed.
- `fvm flutter test --tags integration` against the shared local Supabase (no reset): 82 passed, 5 of them new for fuel. The account tests need `supabase functions serve` running (see `profile.md`); it was started for the run and stopped afterwards.
