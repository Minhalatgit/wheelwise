# App icons

Native icons for the `dev` and `prod` flavors, generated from the SVGs here with `generate.sh`
(needs `resvg` and macOS `sips`; no extra packages). Re-run `./logos/app-icons/generate.sh` after editing any SVG.

Sources (512-space gauge geometry, `#14181C` ink, amber `#F2A900` needle):

- `prod.svg` / `dev.svg`: full-bleed square (iOS; OS applies the mask). `dev.svg` adds a bottom amber "DEV" band (lettering is paths).
- `legacy-prod.svg` / `legacy-dev.svg`: same, rounded corners, for pre-API-26 Android `ic_launcher.png`.
- `adaptive-foreground*.svg`: transparent 108dp-canvas foreground, content within the 66dp safe zone. The dev one has a small in-zone "DEV" pill.
- `monochrome*.svg`: single-colour layer for Android 13 themed icons (dev has the DEV pill with letters knocked out).

Outputs: `android/app/src/main/res/mipmap-*` (prod, plus `mipmap-anydpi-v26/ic_launcher.xml` and `values/ic_launcher_background.xml`),
`android/app/src/dev/res/mipmap-*` (dev override, same file names), `ios/Runner/Assets.xcassets/AppIcon.appiconset` (prod) and
`AppIcon-Dev.appiconset` (dev; selected via `ASSETCATALOG_COMPILER_APPICON_NAME` in the three `*-dev` build configurations).
iOS PNGs are flattened (PNG -> JPEG -> PNG with `sips`) so they have no alpha channel.
