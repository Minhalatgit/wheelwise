# Decisions — `oil-change` branch

PLAN.md phase 1 step 6, oil change half: the Oil change screen, Log an oil change, reminders and local notifications. The Notifications inbox is the `notifications` branch.

## ⚠️ Needs your review / action

| # | Item | What I did | What you need to do |
|---|---|---|---|
| 1 | Not tried on a device | Pages and logic are covered by tests; the Android and iOS simulator builds succeed, but no notification was seen on a phone or simulator. | On Android and iOS: turn a reminder on, allow notifications, log a change, add fuel past the threshold. |
| 2 | Apply the migration | `20261203150000_oil_change_reminders.sql`. On the shared local database it was applied with `psql`, so it is not in the local migration history. | Run `supabase db reset` locally once both branches are merged, and `supabase db push` on dev / prod. |
| 3 | Permission when the km reminder is already on | It is on by default, so permission is also asked after logging an oil change while any reminder is on, not only when a switch is turned on. | Confirm. |
| 4 | Device reminders need the app to run | The km notification fires when the app is running and sees the odometer change. The time reminder is scheduled ahead. Neither follows changes made on another device until the app is opened. | Fine for v1; push is phase 3. |
| 5 | Expense and oil change stay independent | Deleting an oil change deletes its expense (and receipt) after one confirmation. Editing or deleting that expense in Expenses does not change the oil change. | Confirm. |
| 6 | Shared files outside `_initOilChange` / `_oilChangeRoutes` | `app/app.dart` provides `OilReminderBloc` and `OilReminderSync`; Home has a temporary button (`TODO(decision)`); Android Gradle / manifest and iOS `AppDelegate` set up notifications. | Keep both sides on merge conflicts. |
| 7 | Distance and months are fixed | The screen switches reminders on and off; "300 km" and "3 months" can't be edited (as in the prototype). | Confirm. |

## Behaviour

- Next due = latest oil change (date, then created) odometer + the vehicle's interval. Without a logged change there is no countdown and no reminder.
- Odometer rule: a change dated today can't be below the vehicle's odometer; no change can be below an earlier day's oil change. Older dates may be back-filled.
- Cost is required; 0 creates no expense. No editing of a logged change: delete and log again.
- Time reminder: 9:00 local on last change + 3 months (clamped to month end); if that has passed, shown once.
- Each reminder shows once per due cycle. Signing out or deleting a vehicle cancels its reminders.
- Notification text uses the device language (English fallback). Tapping one opens the app.
- Refused permission: the choice is still saved and a snackbar explains how to allow it.

## Database

- `vehicles.oil_km_reminder` (default true), `oil_changes.due_notified_at` (one notification per cycle).
- `add_oil_change_due_notification` (security definer, not callable by clients) inserts `oil_change_due` with `{vehicle_id, vehicle_name, km_left}`. Its triggers are deferred to commit, so `log_oil_change` doesn't report the old cycle halfway through.
- `delete_oil_change(id)` removes the change and its expense, returning the receipt path.

## Packages

`flutter_local_notifications`, `timezone`, `flutter_timezone` (PLAN.md §5). Reminders use inexact alarms, so no exact-alarm permission.
- Android now compiles against SDK 37 or later (required by the plugin) with core library desugaring.

## Verification

- `dart format` applied; `fvm flutter analyze`: no issues.
- `fvm flutter test --exclude-tags integration`: 962 passed.
- Integration tests on the shared local Supabase: 97 passed in the full run; the 3 Delete account tests need `supabase functions serve delete-account` and passed when rerun with it. The oil change file, with one test added afterwards (deleting a user with oil changes), passed 8 of 8.
- Debug builds of the dev flavor: Android APK and iOS simulator both succeed.
