# Trip tracking (branch `trips`)

Phase 2 trip tracking. Depends on PR #11 (`bundle-id`) and should merge after the
social sign-in PR.

## Needs your review

1. **Real-device testing has not been done.** Check on an iPhone and on Android
   (including one with aggressive battery saving, such as Xiaomi, Oppo, Vivo or
   Samsung):
   - recording with the screen locked and with the app in the background;
   - the app swiped away from recents, and force-quit;
   - reopening after a kill: "interrupted", Resume, End and Discard;
   - the permission steps: allow, deny, deny forever, approximate location only,
     location switched off, notifications refused;
   - tapping the recording notification (Android should open the live screen);
   - the iOS background location indicator and a long drive;
   - start and end place names (reverse geocoding);
   - distance against the vehicle's odometer over a known route;
   - battery use.
2. **Maps have never been shown.** There is no access token, so only the
   placeholder has been exercised. Check once one exists (Mapbox replaced Google
   Maps; see `mapbox-maps.md`).
3. **Home distance for the month** (`TODO(decision)` in
   `get_home_dashboard.dart`): it comes from odometer readings, and falls back to
   the sum of recorded trips when there are not enough readings. Trips do not
   change the odometer, so the two can differ.
4. **No "Open" button on the recording notification.** Tapping the notification
   is the open action. A button that opens the app would need the "display over
   other apps" permission on Android.
5. **The iOS recording notification is static** (no live distance) and tapping it
   only opens the app.
6. **Not applied to hosted Supabase.** The migration
   `20261204100000_trip_saved_and_monthly_summary.sql` was only run locally. It
   needs the `pg_cron` extension.
7. **Monthly summary rules:** runs on the 1st at 09:00 Asia/Karachi for the
   previous month, only for users with fuel or expenses above zero.
8. **Filter numbers** are estimates to tune on real drives: readings worse than
   50 m, moves under 8 m and speeds over 70 m/s are ignored; trips under 100 m
   are not saved.

## Decisions

- Android records in the foreground service's isolate. iOS records in the main
  isolate, because the plugin only runs iOS background tasks for short periods.
  So on iOS a force-quit ends recording.
- The active trip is buffered in two files on the device. It is shown only to the
  account that started it. Signing out stops recording but keeps the buffer.
  Another account starting a trip replaces it. Deleting the account leaves the
  buffer on the device.
- An interrupted trip ends at its last reading. Resuming counts the gap in the
  duration.
- The app creates the trip id, so a retried upload cannot save a trip twice.
  `TripModel.toJson` therefore includes `id`.
- A failed save keeps the buffer. If the vehicle was deleted during the trip,
  saving keeps failing and the user has to discard.
- Two new `ValidationReason` values: `noVehicle` and `tripTooShort`.
- Place names are looked up once when the trip ends and not filled in later.
- Approximate-only location blocks starting a trip.
- Trip history shows the default vehicle, without pagination (Supabase returns at
  most 1000 rows).
- iOS reuses the oil change feature's `LocalNotificationDataSource`.
- `UIBackgroundModes` includes `fetch` and a
  `BGTaskSchedulerPermittedIdentifiers` entry because the foreground task plugin
  registers that task.
- Location permission is "While using" only.
