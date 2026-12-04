# Wheelwise — Feature Plan (v2, LOCKED, aligned with prototype)

## Context
The scaffold exists (theme feature, DI, router, env/flavors, core Result/Failure). No product features yet. A clickable prototype now exists at `prototype/Wheelwise-Prototype.html` (20 screens). This plan fixes **scope, data model and build order** to match it. **This plan is locked.** Scope, data model, packages and build order are agreed (section 8). Changes from here on are made only on request and recorded in section 8. The open items left don't block phase 1.

The prototype is localised for Pakistan: amounts in **Rs**, distances in **km**, volume in **litres**, local phone and plate formats.

---

## 1. Screens in the prototype

| Area | Screens |
|---|---|
| Auth | Sign in (email/password, forgot password link, **Continue with Google**), Create account |
| Shell | Bottom nav: **Home · Garage · Trips · Profile** |
| Home | Dashboard, Notifications |
| Vehicles | My vehicles (Garage), Add / edit vehicle |
| Fuel | Fuel log, Add fuel |
| Expenses | Expenses, Add expense |
| Maintenance | Oil change |
| Trips | Trip settings, Live trip (map), Trip history |
| Profile | Profile, Edit profile |
| Help | FAQs, Contact support, Assistant chatbot |
| Account | Delete account |

---

## 2. v1 feature set

| # | Feature | Verdict | What the prototype shows / notes |
|---|---|---|---|
| 1 | Auth | **Keep** | Sign in: email + password, "Forgot password?" (6-digit email OTP, as before), **Continue with Google**. Sign up: full name, email, phone (optional), password (min 8 chars), **must agree to Terms and Privacy Policy**. Google sign-in needs the bundle ID and OAuth client IDs, and on iOS Apple requires an equivalent privacy-focused login next to it (in practice **Sign in with Apple**). Until the bundle ID is decided, the Google button and the Terms / Privacy links show a **plain snackbar** (localised "coming soon" text). |
| 2 | Profile + edit | **Keep** | Profile: avatar initials, name, email, menu (Edit profile, Notifications with unread badge, Trip tracking, Chat with assistant, FAQs, Contact support, Log out, Delete account, app version), plus a new **Appearance** row (section 2.1). Edit profile: **change photo**, full name, **phone**, **city**; email is shown **read-only** in v1. |
| 3 | Vehicles CRUD | **Keep** | Fields: **type (Car / Bike)**, make, model, year, registration no., current odometer (km), fuel type (**Petrol, Diesel, CNG, Hybrid**), **oil change interval (km)** pre-filled by type (**3,000 car / 1,000 bike**), "Use as default vehicle". Garage list shows type, odometer, fuel, "Default" badge, Edit and Delete. No nickname, no vehicle photo. |
| 4 | Default vehicle | **Keep (decided)** | One concept, called **default vehicle** everywhere in the UI and code. It drives Home, quick-add, fuel/expense/oil screens and trips. Home's Switch action and tapping a card in Garage both change the default vehicle. The prototype's "current vehicle" / "make it current" / "Default for trips" wording is replaced with "default vehicle". |
| 5 | Fuel log | **Separate feature (changed)** | The prototype has its own Fuel log and Add fuel screens, and the Expenses total is labelled "excl. fuel". Add fuel: date, odometer, litres, price per litre, auto total, **full tank** toggle ("used to calculate average"), station (optional). Fuel log: monthly litres, spend, average km/L, entries with station, odometer, litres and price/L. Fuel economy is worked out from consecutive full-tank entries in a use case. |
| 6 | Expenses | **Keep** | Categories: **Service, Repair, Car wash, Parking, Toll, Insurance, Tyres, Other**. Add expense: amount, category, date, odometer (optional), note (optional), **receipt photo**. Expenses screen: month picker, monthly total excl. fuel, breakdown by group (Service & repair, Parking & tolls, Car wash, Other), entry list. |
| 7 | Oil change | **Replaces generic "service reminders"** | Dedicated screen per vehicle: km left, last change / now / next due, **"Notify at 300 km left"** toggle, **"Every 3 months even if km is low"** toggle, **Log an oil change**, history (odometer, oil brand/grade, date, cost). A logged oil change also shows up in Expenses as a Service entry. Other reminder types (insurance, tyres) are out of v1. |
| 8 | Trip tracking | **Keep, phase 2, manual (decided)** | The user **taps Start trip** and **taps End trip**. Nothing records unless the user started a trip; there is no automatic detection. While a trip runs, recording continues with the screen locked or the app in the background, and a notification shows distance and time with an Open action. Live trip: Mapbox map, distance, duration, avg speed, **End trip**. Trip settings: default vehicle and permission status only (the prototype's automatic toggle and "start above 10 km/h" rule are removed). See section 4. |
| 9 | Trip history | **Keep, phase 2** | Weekly summary (trips, distance, drive time), a **Start trip** button (replaces the prototype's "Auto-tracking on" status), trips grouped by day with **start → end place names**, distance, duration, start time. Place names need reverse geocoding. Tapping a trip opens **trip detail** (section 2.1). |
| 10 | Home dashboard | **Keep** | Time-of-day greeting, default vehicle + Switch, odometer, average km/L this month, **live trip card** while recording, **oil change due card**, quick actions (Add fuel, Add expense, **Start trip**, Oil change), month summary (**total spent = fuel + expenses**, litres, distance, trips), **recent activity** feed mixing fuel, expenses and trips. |
| 11 | Notifications inbox | **Keep** | Types shown: oil change coming up, trip saved, **monthly summary ready**, **fuel average improved**, welcome. Grouped Today / Earlier, **Mark all read**. Real push (FCM) still deferred; reminders use local notifications. |
| 12 | FAQs | **Keep** | Supabase `faqs` table, **search box**, expandable answers, links to assistant and support. |
| 13 | Contact support | **Keep** | Topic (Trip tracking, Fuel or expenses, Account, Something else), message, **attach screenshot**, "Email us" (shows a **plain snackbar** until the support domain is decided), link to the assistant. |
| 14 | Delete account | **Keep (store requirement)** | Lists what gets removed, **type DELETE to confirm**, Cancel. Edge Function with the service role → `auth.admin.deleteUser`; rows cascade, storage cleaned. |
| 15 | Assistant chatbot | **In prototype; still recommended for v1.1** | Shows quick replies, answers that link into the app (e.g. "Open trip tracking settings"), and a "Human help" button. Needs an LLM behind an Edge Function, cost limits and moderation. If deferred, hide the "Chat with assistant" entries on Profile, FAQs and Support in v1. |

### Removed compared with the previous draft
- **Units and currency settings**: not in the prototype. v1 is fixed to km / litres / PKR, formatted with `intl`. Easy to add later because amounts and distances are stored as plain numbers.
- **Vehicle photo**: not in the prototype. Avatar photo stays.
- **Generic service reminders**: narrowed to oil change.

## 2.1 Screens and states the prototype doesn't have (added by this plan)
The prototype shows the main "happy path" screens only. These are needed for a working app; we build them in the prototype's style.

**Appearance (theme)**
- A row **Appearance** in Profile, under Account, showing the current choice (System / Light / Dark).
- Tapping it opens a bottom sheet with the three options; the choice applies immediately and is saved (existing `ThemeBloc`). No separate Settings page.

**Dark mode**
- The prototype is light only. We derive a dark palette from its colours (dark backgrounds and cards, light text, same green accent tuned for contrast) in `AppColors` / a `ThemeExtension`. Every screen is checked in both modes.

**Sign-up email check and forgot password**
- After Create account, a **Verify email** screen asks for the 6-digit code Supabase emails; the user lands on Home once verified.
- Forgot password: (1) enter email → (2) enter the 6-digit code, with "Resend code" after 60 seconds → (3) new password + confirm → back to Sign in with a success snackbar. Steps 2 of both flows share one code-entry widget.

**When the user has no data yet (empty states)**
- **No vehicles** (right after sign-up): Home and Garage show "Add your first vehicle" with a button to the Add vehicle form. Fuel, expenses, oil change and trips need a vehicle, so their actions lead here too. The first vehicle becomes the default automatically.
- No fuel entries, no expenses this month, no oil changes logged, no trips, no notifications, no FAQ search results: each shows a short message and, where it makes sense, the matching "Add" button.

**Loading and errors**
- First load: a progress indicator; lists support pull-to-refresh.
- Save buttons show a spinner and are disabled while saving.
- A list that fails to load shows an error message with **Retry**; a failed save shows a snackbar. No internet gets its own message.
- Forms validate inline (required fields, numbers, odometer not lower than the last reading, password rules).

**Permissions (asked only when needed)**
- **Location**: asked the first time the user taps Start trip, after a short explanation. If refused, the screen explains why it's needed with an "Open settings" button.
- **Notifications**: asked once after sign-in where push is on (Android), and when the user turns on an oil change reminder or starts the first trip.

**Small screens the prototype links to but doesn't show**
- **Log an oil change** (button on the Oil change screen): date, odometer (pre-filled with the current reading), oil brand/grade (optional), cost. Saving adds it to history, restarts the km countdown, and adds a Service expense.
- **Trip detail** (tap a trip in Trip history): route on a map, start/end place and time, distance, duration, average speed, vehicle, Delete trip.
- **Month switcher** (Expenses and Fuel log show "Dec 2026"): ‹ and › arrows to move between months; no future months.
- **Edit / delete entries**: tapping a fuel entry or expense opens the same form for editing, with Delete. Deleting anything asks for confirmation. Deleting the default vehicle makes another vehicle the default.

---

## 3. Data model (Supabase, RLS `user_id = auth.uid()` on every user table)
- `profiles` (id = auth user id, full_name, phone?, city?, avatar_path? (storage path, not a URL), accepted_terms_at)
- `vehicles` (user_id, type `car|bike`, make, model, year, registration_no, fuel_type `petrol|diesel|cng|hybrid`, odometer_km, oil_interval_km, oil_notify_before_km default 300, oil_time_reminder default false, oil_time_interval_months default 3, is_default; partial unique index: one default per user)
- `fuel_entries` (user_id, vehicle_id, date, odometer_km, litres, price_per_litre, total_amount, is_full_tank, station?)
- `expenses` (user_id, vehicle_id, category, amount, date, odometer_km?, note?, receipt_path?)
- `oil_changes` (user_id, vehicle_id, date, odometer_km, oil_description?, cost, expense_id → `expenses`). Logged through a Postgres function `log_oil_change` that writes both rows in one transaction.
- `trips` (user_id, vehicle_id, started_at, ended_at, distance_m, duration_s, polyline (encoded), start_label?, end_label?)
- `notifications` (user_id, type, payload jsonb, read_at?): no title/body; the app renders localized text from `type` + `payload`
- `faqs` (public read), `support_tickets` (user_id, topic, message, attachment_path?; insert own)
- A trigger keeps `vehicles.odometer_km` at the highest reading from fuel entries, expenses and oil changes. Trips do not change it. Odometer drives the oil-change countdown.
- Storage buckets (path-scoped RLS): `avatars`, `receipts`, `support-attachments`
- Later: `chat_messages`

**Derived values (use cases, not stored):** fuel average (km/L between full tanks), month totals, oil change km left / next due, weekly trip stats.

**Generated notifications:** "fuel average improved" and "oil change coming up" are created when a fuel entry or oil change is saved. "Monthly summary ready" needs a scheduled job (`pg_cron` or a scheduled Edge Function).

## 4. Trip tracking: how it works (manual start / end)
- **Start:** the user taps Start trip (Trips tab, Home quick action). It uses the default vehicle. The app starts a location **foreground service** and shows the "Recording trip" notification.
- **During the trip:** GPS points are collected while the app is open, in the background or with the screen locked. Points are buffered on the device so nothing is lost if the network drops. The Home live trip card and the Live trip screen show distance, time and average speed.
- **End:** the user taps End trip (Live trip screen or the notification's Open action). The trip is saved with an encoded polyline, distance, duration, and start/end place names (reverse geocoding), and a "Trip saved" notification is added. The vehicle odometer is not changed.
- **Permissions are lighter than the prototype's:** because the user starts the trip while the app is open, **"While using the app" location is enough** on both platforms. No "Allow all the time", so no Play background-location declaration form or demo video, and a simpler App Store review.
- **Android:** the foreground service keeps recording if the user swipes the app away. Some OEMs (Xiaomi, Oppo, Vivo) still kill it, so Trip settings shows a "turn off battery optimisation" tip as a recommendation, not a requirement.
- **iOS:** recording continues in the background (blue location indicator). If the user **force-quits** the app, iOS stops it; the trip is saved up to that point and can be ended next time the app opens.
- **Packages (decided, free):** `geolocator` + `flutter_foreground_task`. No activity-recognition package needed.

## 5. Packages (locked list; **all approved**, 2026-12-03)
Every package below is approved. Each is added to `pubspec.yaml` by the ticket for the step that needs it, not before. Nothing outside this list gets added without asking. Step 1 (email/password auth) needs no new package.

| Step | Package | Why |
|---|---|---|
| P1 · 2 Profile | `image_picker` | Avatar photo; reused for receipt photos (step 5) and support screenshots (step 8) |
| P1 · 6 Oil change | `flutter_local_notifications` | Oil change reminders on the device; also asks for notification permission |
| P1 · 6 Oil change | `timezone` + `flutter_timezone` | Schedule the "every 3 months" reminder at the right local time (`flutter_timezone` reads the device's time zone) |
| P1 · 9 Social sign-in | `google_sign_in` | Continue with Google (native ID token → `signInWithIdToken`) |
| P1 · 9 Social sign-in | `sign_in_with_apple` | Apple requires an equivalent login option on iOS next to Google |
| P2 Trips | `geolocator` | GPS points during a trip; also asks for location permission and opens app settings |
| P2 Trips | `flutter_foreground_task` | Keeps recording in the background, with the "Recording trip" notification |
| P2 Trips | `path_provider` | Folder for the on-device file that buffers a trip's GPS points until it's uploaded |
| P2 Trips | `mapbox_maps_flutter` | Live trip map and route on trip detail (one optional public Mapbox token per flavor; replaced `google_maps_flutter`, 2026-12-05) |
| P2 Trips | `geocoding` | Start / end place names, e.g. "Clifton → DHA Phase 6" |
| P3 Push | `firebase_core` | Required by FCM; per-flavor Firebase config files (needs the bundle ID) |
| P3 Push | `firebase_messaging` | Device FCM token (saved to `device_tokens`) and receiving push notifications |
| UI polish | `pinput` | Boxed 6-digit code input on verify email and forgot password (approved 2026-12-05) |
| Links | `url_launcher` | Terms / Privacy links and "Email us" (addresses from the env files; "coming soon" while unset) |

**Dropped:** `permission_handler` (`geolocator` and `flutter_local_notifications` request their own permissions) and `sqflite` (a trip's points fit in a small file).

## 6. Navigation
- `StatefulShellRoute` in `app_router.dart` with four branches: Home, Garage, Trips, Profile. Full-screen routes on top for forms, Notifications, Fuel, Expenses, Oil change, FAQs, Support, Delete account.
- The Trips tab ships with phase 2; until then hide the tab and the Trips quick action, or show a "coming soon" state.

## 7. Build order (each feature: domain → data → presentation → wiring, tests at every step per AGENTS.md)
**Phase 1 (core MVP)**
1. Auth with email/password + verify email + forgot password (6-digit codes); `profiles` trigger on sign-up; AuthBloc router redirect; terms checkbox
2. App shell (bottom nav) + dark palette + Profile + Edit profile (incl. avatar) + Appearance sheet + Log out
3. Vehicles CRUD + default vehicle + oil interval defaults by type
4. Fuel log + fuel average use case
5. Expenses (incl. receipt photo)
6. Oil change (log, history, km/time reminders, local notifications) + Notifications inbox
7. Home dashboard (replaces the `features/home/` placeholder)
8. FAQs, Contact support, Delete account (Edge Function)
9. Google + Apple sign-in (once the bundle ID is decided)

**Phase 2:** manual trip tracking (start / end), live trip map, trip history + detail, trip notifications, monthly summary job.
**Phase 3 (v1.1):** assistant chatbot, push notifications, charts, units/currency settings.

## 8. Decisions

### Agreed earlier and still valid
- Chatbot **deferred to v1.1** (prototype includes it; entry points hidden in v1).
- Home dashboard is in v1; avatar photos via `image_picker` + Storage.

### Changed by the prototype (confirmed)
- **Fuel is a separate feature again**, not an expense category (the earlier draft merged them). Home's "Total spent" still adds both.
- **Google sign-in is in v1** (the earlier draft had no social login), which brings in Sign in with Apple and makes the bundle ID a phase 1 dependency.
- **Units/currency setting and vehicle photos are dropped**; service reminders narrowed to oil change.

### Decided
- "Current vehicle" and "default for trips" are **one concept, worded "default vehicle" everywhere**.
- Email is **read-only** in Edit profile for v1.
- Trip tracking is **manual start / end** (no automatic detection), using the **free** packages (section 4).
- Theme is changed from an **Appearance** row in Profile (bottom sheet), no separate Settings page.
- Missing screens and states (section 2.1) are specified by this plan.
- **Push notifications use FCM** (phase 3): app saves its FCM token to a `device_tokens` table (RLS); a trigger on `notifications` calls an Edge Function `send-push` that sends through the FCM HTTP v1 API with a service-account key held in Supabase secrets. iOS delivery goes through APNs (needs an APNs key from the Apple Developer account). v1 stays on local notifications + the in-app inbox.
- Implementation patterns are fixed in `docs/PATTERNS.md` (2026-12-03), including: image picking is shared in `core/media/` (own domain/data folders), uploads belong to each feature; `ValidationFailure` carries a `ValidationReason` (+ optional `limit`) so business rules get specific localized messages.
- **All packages in section 5 are approved** (2026-12-03); each is added by the ticket that needs it.
- Notification permission is **also asked once after sign-in**, so users who never set a reminder or start a trip still get pushes (2026-12-04).
- Bundle ID is **`com.wheelwise.app`** (`.dev` suffix for dev) (2026-12-04).
- Support email domain and Terms / Privacy URLs move to the **production plan** (`docs/PRODUCTION.md`). Until then, the Terms / Privacy links and "Email us" show a **plain snackbar** with localised text.
- Sign-in stays on **Supabase Auth** (no Firebase Auth). Google and Apple code is written now; the Google client IDs and the Apple Developer account move to the production plan. While unconfigured, the buttons show a clear localised message (2026-12-04).
- Trip maps use **Mapbox** instead of Google Maps (2026-12-05). The Mapbox token is in the **production plan**; builds without it must still work.
- **Trips do not change the vehicle odometer** (2026-12-04).

### Still open
- Support email domain, Terms / Privacy Policy URLs.
- First step: **Auth (email/password)**, phase 1 step 1.

## Verification (per feature, once building starts)
- `fvm flutter analyze` clean; `fvm flutter test --exclude-tags integration` green
- `supabase db reset` then `fvm flutter test --tags integration` (migrations + RLS)
- Manual run on iOS + Android, dev flavor, light + dark; for trips, test with the screen locked, app backgrounded, swiped away and force-quit on real devices, including at least one aggressive-battery Android OEM
