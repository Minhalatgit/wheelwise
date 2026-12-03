# Decisions — `expenses` branch

PLAN.md phase 1 step 5 (feature row 6): the Expenses month view with the group breakdown, add / edit / delete expense, and the receipt photo. Everything follows `AGENTS.md`, `docs/PLAN.md` and `docs/PATTERNS.md`; below are the choices those documents didn't settle.

## ⚠️ Needs your review / action

| # | Item | What I did | What you need to do |
|---|---|---|---|
| 1 | No way to reach the screens yet | The `expenses`, `expenseNew` and `expenseEdit` routes are wired, but nothing links to them. Home is still a placeholder (`TODO(decision)` in `app_router.dart`). | The Home branch (step 7) adds "Add expense" and "See expenses". Say if you want a temporary link sooner. |
| 2 | Odometer rule and back-dated expenses | A new expense, or a changed reading, can't be lower than the vehicle's odometer, even if the expense is dated in the past (the field is optional, so it can be left empty). An unchanged old reading stays valid when editing (`TODO(decision)` in `add_expense.dart`). | Confirm, or ask to apply the rule only to expenses dated today. Keep Fuel log consistent. |
| 3 | Which group Tyres and Insurance belong to | Service & repair = service, repair. Parking & tolls = parking, toll. Car wash. **Other = insurance, tyres, other** (`TODO(decision)` in `expense_category.dart`). | Confirm, or move Tyres to Service & repair. |
| 4 | Vehicle chip is read-only | Screens show the default vehicle's name; the prototype's drop-down is not built (`TODO(decision)` in `expense_vehicle_label.dart`). Change the default vehicle in Garage. | Confirm. |
| 5 | Expenses created by an oil change | They appear as normal Service expenses and can be edited or deleted here. That doesn't change the oil change's own cost; deleting one only unlinks it (the DB sets `expense_id` to null). | The oil change branch decides whether the two should stay in sync. |
| 6 | Receipts of deleted vehicles | Deleting a vehicle removes its expense rows (cascade) but leaves their receipt files in Storage. Delete account does remove them. | Decide whether to clean these up (e.g. in the vehicle delete flow or a scheduled job). |
| 7 | Not tried on a device | Pages are covered by widget tests in light and dark; nothing was run on a simulator, and the camera / gallery flow is untested on real hardware. | Run once on a device after item 1. |

## Domain

- `Expense`, `ExpenseCategory` (carries its `ExpenseGroup`), `ExpenseDetails` (what the form sends, with `normalized()` and `isValid`), `ExpenseMonthSummary` (total and group totals, added up in whole paisa).
- Use cases: `GetExpenseMonth`, `GetExpense`, `AddExpense`, `UpdateExpense`, `DeleteExpense`. Add / Update also read `VehicleRepository` for the odometer rule (PATTERNS §6).
- Limits: amount above 0 up to `numeric(12,2)`, rounded to 2 decimals; date from 2000 to today (no future dates, as the month switcher can't show them); odometer 0–9,999,999; note 500 code points, blank saved as `null`.

## Data

- A month is `date >= 1st` and `< 1st of next month`, newest date first, then newest created.
- Receipts: `receipts/<uid>/<millisecondsSinceEpoch>.<ext>`, extension from the MIME type. Upload, then write the row; if the write fails the upload is deleted.
- Replacing or removing a receipt deletes the old file only after the row is updated; deleting an expense deletes the row, then the file. Those cleanups are best-effort and only logged.
- Only `getExpense` signs a receipt URL (the list shows a paperclip, not the photo). If signing fails the expense still opens, with a placeholder.

## Presentation

- `ExpensesBloc` follows the default vehicle through `WatchDefaultVehicle`. Loads share one `restartable` handler, so a slow earlier month can't overwrite the newest one. Reloading the shown month keeps the data; a failure then is a snackbar.
- `ExpenseFormBloc` holds the receipt choice; nothing is uploaded until Save. "Remove photo" on a just-picked photo brings back the stored one. Save and Delete are `droppable`.
- Adding uses the default vehicle; editing shows the expense's own vehicle. Vehicles can't be changed from the form.
- Category has no default and is required. The date defaults to today, also when adding from a past month.
- Delete is in the edit form only, behind a confirm dialog.
- The breakdown shows only groups that have expenses.
- With no vehicles, both screens show "Add your first vehicle…" with Add vehicle.
- Amounts are shown as whole rupees (the shared `amountRupees` format); paisa are kept in the database.

## Shared code

- `core/widgets/month_switcher.dart` (from the foundation) is reused unchanged.
- `vehicles/presentation/widgets/vehicle_labels.dart` (`displayName`) is imported by the expense screens. If a third feature needs it, move it to `core/`.
- Touched: `injection.dart` (`_initExpenses()` + imports), `app_router.dart` (`_expenseRoutes()` + imports), `app_en.arb` (one `expense…` block at the end). Expect small merge conflicts with `fuel-log` in these three; keep both sides.
- No migration, no new package.

## Verification

- `dart format .` applied; `fvm flutter analyze`: no issues.
- `fvm flutter test --exclude-tags integration`: 799 passed.
- `fvm flutter test --tags integration` against the shared local Supabase (no `db reset`): 85 passed in the full run; the 3 Delete account tests need the Edge Function and passed when rerun with `supabase functions serve delete-account` (stopped afterwards).
- Pages are tested in light and dark in widget tests. The narrow-screen test uses 360 px: with the test font, the shared month switcher overflows at 320 px and large text.
