# Mapbox trip map (branch `mapbox-maps`)

The owner approved replacing `google_maps_flutter` with `mapbox_maps_flutter`
(3.36.1) on 2026-12-05.

## Needs your review

1. **Create the Mapbox account and token** (`docs/PRODUCTION.md` item 23). Until
   then the trip map is a placeholder.
2. **The map has never been rendered.** Without a token, only widget tests and
   an Android debug build were run. On a real device check: tiles load, route
   line, start and end markers, whole-route fit on trip detail, following on the
   live trip (and that panning is not undone by every update), light and dark,
   switching theme while the map is open.
3. **Payment method.** Mapbox allows sign-up without a card, but that is a trial
   with usage caps (100 monthly active users for mobile maps) and one token you
   can't rotate. Reaching a cap blocks all APIs. Add a card before launch.
4. **Markers changed look.** Google's default pins are now circles: start in the
   theme's primary colour, end in its error colour, so no image assets are
   needed.
5. **Telemetry.** The Mapbox SDK collects usage data. Its opt-out is behind the
   map's attribution button. Cover it in the privacy declarations (item 16).
6. **iOS is not built or run.** There is no Apple Developer account. The Google
   Maps pins were removed from both `Package.resolved` files by hand; Xcode adds
   the Mapbox pins on the next iOS build, so commit that change then.

## Decisions

- **Token:** optional `MAPBOX_ACCESS_TOKEN` per env file, set once in
  `bootstrap`. Only `pk.` tokens are accepted: another kind stops the Android
  build and app startup, because env files ship inside the app.
- **No secret download token and no Gradle changes.** The plugin adds Mapbox's
  public releases Maven repository itself.
- **Styles:** Mapbox Light and Dark, following the app theme. The map view is
  recreated when the theme changes. (The Google map was always light.)
- **Scale bar hidden** to match the old map. The logo and attribution stay, as
  Mapbox requires them.
- **Testing:** widget tests check the placeholder, style and viewport. Drawing
  the line and markers and moving the camera happen in the native view and are
  not covered by tests.
