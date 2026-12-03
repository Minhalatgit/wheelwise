# Decisions — `home` branch

PLAN.md phase 1 step 7 (feature row 10): the Home dashboard replaces the placeholder. Everything follows `AGENTS.md`, `docs/PLAN.md` and `docs/PATTERNS.md`; below are the choices those documents didn't settle.

## Needs your review / action

| # | Item | What I did | What you need to do |
|---|---|---|---|
| 1 | When the oil change card shows | Only while due: 300 km or less left, or the time reminder is on and its date has come. It ignores the km reminder switch. | Confirm, or ask for it to show always after the first logged change. |
| 2 | Distance this month | Without trips it comes from odometer readings (fuel, expenses, oil changes): highest reading before the month (else the month's lowest) to the month's highest. If the last earlier reading is old, the gap counts into this month. Edits to the odometer in the vehicle form are not counted. | Confirm. |
| 3 | Recent activity | The five latest fuel entries and expenses from this month and last month. | Confirm. |
| 4 | Switch | Opens Garage, where tapping a vehicle makes it the default (as in the prototype). | Confirm. |
| 5 | Phase 2 items left out | No live trip card, Start trip quick action or Trips figure. | Nothing. |
| 6 | `AGENTS.md` is out of date | It still calls `features/home/` a presentation-only placeholder. Home now has `domain/` and `presentation/`, and no `data/` because it reads through other features' repositories. | Say if I should update that line. |
| 7 | Not tried on a device | Covered by widget tests in light and dark; nothing was run on a simulator. | Run the dev flavor once. |

## Design

- `GetHomeDashboard` combines the fuel, expense and oil change repositories and `CalculateFuelAverage`. Any failed read fails the whole dashboard (`ErrorView` + Retry). A failed profile read only drops the name from the greeting.
- "Total spent" is this month's fuel plus expenses; oil change costs are already expenses.
- Home reloads on default vehicle changes, pull-to-refresh, after returning from a screen it opened, and when its tab becomes visible again (`TickerMode`).
- The unread dot reuses `NotificationBadgeBloc`.
- The placeholder's theme selector (`ThemeModeSelector`) and its strings are removed; Appearance in Profile replaces it.
- No migration and no new package.
