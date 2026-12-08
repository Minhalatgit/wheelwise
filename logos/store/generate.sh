#!/usr/bin/env bash
# Regenerates the Google Play store graphics. Requires: resvg, sips (macOS).
# play-icon.png: 512 x 512, 32-bit PNG, full square (Play applies its own mask).
# feature-graphic.png: 1024 x 500, 24-bit PNG without alpha.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; tmp="$(mktemp -d)"
resvg "$here/../app-icons/prod.svg" "$here/play-icon.png" --width 512 >/dev/null
resvg "$here/feature-graphic.svg" "$tmp/f.png" --width 1024 >/dev/null
# PNG -> JPEG -> PNG drops the alpha channel.
sips -s format jpeg -s formatOptions 100 "$tmp/f.png" --out "$tmp/f.jpg" >/dev/null
sips -s format png "$tmp/f.jpg" --out "$here/feature-graphic.png" >/dev/null
rm -rf "$tmp"
