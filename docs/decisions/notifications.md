# Decisions — `notifications` branch

PLAN.md phase 1 step 6, the Notifications inbox half: inbox screen, Profile row with unread badge, and the "fuel average improved" notification. Oil change reminders are the `oil-change` branch.

## ⚠️ Needs your review / action

| # | Item | What I did | What you need to do |
|---|---|---|---|
| 1 | What "fuel average improved" means | The saved entry's month average (one decimal) is higher than the **previous calendar month's**. At most one per vehicle per month. Months older than last month are ignored. No previous-month average, no notification. | Confirm. |
| 2 | Oil change tap | `/oil-change` isn't registered on this branch, so tapping only marks as read (`TODO(decision)` in `notifications_page.dart`). It starts opening the screen once `oil-change` is merged. | After both merge, tap one and check; the route check and TODO can then be removed. |
| 3 | Which vehicle the oil change screen shows | The tap passes no vehicle, so a notification about a non-default vehicle opens whatever that screen shows by default. | Say if it should open that vehicle. |
| 4 | Badge freshness | The count loads when Profile is first opened, on pull-to-refresh and after leaving the inbox. It doesn't update live. | Say if you want Realtime (needs a migration adding `notifications` to the publication). |
| 5 | Way into the inbox | Profile row only. The prototype's Home bell belongs to the dashboard (step 7). | Nothing. |
| 6 | Hosted database | New migration `20261203150001_fuel_average_notification.sql`; applied to the local database with `psql` only (not recorded in the local migration history). | Push it to dev and prod with the other migrations. |
| 7 | Not tried on a device | Covered by widget tests in light and dark. | Run once on a simulator. |

## Payloads

| Type | Payload | Created by |
|---|---|---|
| `welcome` | none | foundation |
| `fuel_average_improved` | `vehicle_id`, `vehicle_name`, `month` (`yyyy-MM-01`), `km_per_litre`, `previous_km_per_litre` | this branch |
| `oil_change_due` | `vehicle_id`, `vehicle_name`, `km_left` (can be ≤ 0) | `oil-change` |
| `trip_saved` | `distance_m`, `start_label?`, `end_label?` | phase 2 (proposed shape) |
| `monthly_summary` | `month`, `total_spent` | phase 2 (proposed shape) |

A missing or wrongly typed value shows a general sentence for the type; a type the app doesn't know shows "New notification".

## Behaviour

- The inbox shows the newest 100. "Today" is the device's local day.
- Tapping marks as read; then oil change → Oil change, fuel average → Fuel log, monthly summary → Expenses. Welcome and trip saved stay in the inbox.
- A failed refresh or mark-as-read keeps the list and shows a snackbar. A failed badge count is silent.
- No delete in the inbox (not in the plan).
- The average is computed in SQL (`fuel_month_average`) with the same rules as `CalculateFuelAverage`; a change to one must be made in both.
- `ProfileMenuTile` gained `badgeCount`. No new package.
