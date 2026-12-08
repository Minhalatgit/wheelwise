#!/usr/bin/env bash
# Builds the Google Play phone screenshots from the raw app captures in src/.
# Output: 1080 x 1920 (9:16), 24-bit PNG without alpha. Requires: resvg, sips (macOS).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; tmp="$(mktemp -d)"

# name|headline line 1|headline line 2|subtitle
shots=(
  "garage|Every vehicle|in one garage|Cars and bikes, side by side"
  "trips|Track|every trip|Distance and drive time, logged for you"
  "trip-privacy|Private|by design|Nothing is recorded until you tap Start trip"
  "add-vehicle|Set up|in seconds|Pick the make, model and year. Done."
  "sign-in|Every kilometre,|every rupee|Fuel, expenses, oil changes and trips"
)

i=0
for shot in "${shots[@]}"; do
  IFS='|' read -r name h1 h2 sub <<<"$shot"
  i=$((i + 1))
  img="$(base64 <"$here/src/$name.jpeg" | tr -d '\n')"
  # The source is 720 x 1600; it is shifted up 64 px so the phone's status bar is clipped away.
  cat >"$tmp/s.svg" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="1920" viewBox="0 0 1080 1920">
  <defs>
    <radialGradient id="glow" cx="540" cy="1100" r="760" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#4CC38A" stop-opacity="0.22"/>
      <stop offset="1" stop-color="#4CC38A" stop-opacity="0"/>
    </radialGradient>
    <clipPath id="screen"><rect x="180" y="440" width="720" height="1600" rx="46"/></clipPath>
  </defs>
  <rect width="1080" height="1920" fill="#14181C"/>
  <rect width="1080" height="1920" fill="url(#glow)"/>
  <g font-family="Helvetica Neue, Helvetica, Arial, sans-serif" text-anchor="middle">
    <rect x="508" y="96" width="64" height="6" rx="3" fill="#4CC38A"/>
    <text x="540" y="212" font-size="84" font-weight="700" fill="#FFFFFF">$h1</text>
    <text x="540" y="306" font-size="84" font-weight="700" fill="#FFFFFF">$h2</text>
    <text x="540" y="372" font-size="36" fill="#C9CFD3">$sub</text>
  </g>
  <rect x="164" y="424" width="752" height="1600" rx="62" fill="#2A3036"/>
  <rect x="166" y="426" width="748" height="1600" rx="60" fill="none" stroke="#3D454C" stroke-width="2"/>
  <image x="180" y="376" width="720" height="1600" clip-path="url(#screen)" href="data:image/jpeg;base64,$img"/>
</svg>
SVG
  resvg "$tmp/s.svg" "$tmp/s.png" --width 1080 >/dev/null
  # PNG -> JPEG -> PNG drops the alpha channel.
  sips -s format jpeg -s formatOptions 100 "$tmp/s.png" --out "$tmp/s.jpg" >/dev/null
  sips -s format png "$tmp/s.jpg" --out "$here/0$i-$name.png" >/dev/null
done
rm -rf "$tmp"
