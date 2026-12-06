#!/usr/bin/env bash
# Regenerates all native app icons from the SVG sources in this folder.
# Requires: resvg, sips (macOS). Run from anywhere.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; root="$here/../.."
res="$root/android/app/src"; tmp="$(mktemp -d)"
r() { resvg "$1" "$2" --width "$3" >/dev/null; }

# Android: density -> launcher px (48dp) / adaptive layer px (108dp)
for d in mdpi:48:108 hdpi:72:162 xhdpi:96:216 xxhdpi:144:324 xxxhdpi:192:432; do
  IFS=: read -r n l a <<<"$d"
  for f in prod:main dev:dev; do
    v=${f%%:*}; s=${f##*:}; out="$res/$s/res/mipmap-$n"; mkdir -p "$out"
    r "$here/legacy-$v.svg" "$out/ic_launcher.png" "$l"
    if [ "$v" = prod ]; then fg=adaptive-foreground; mono=monochrome; else fg=adaptive-foreground-dev; mono=monochrome-dev; fi
    r "$here/$fg.svg" "$out/ic_launcher_foreground.png" "$a"
    r "$here/$mono.svg" "$out/ic_launcher_monochrome.png" "$a"
  done
done

# iOS: single 1024 universal image per appearance (Xcode 14+; iOS generates every size,
# deployment target is 15.0). Each master is flattened (PNG -> JPEG -> PNG drops alpha);
# tinted is additionally converted to grayscale.
ios="$root/ios/Runner/Assets.xcassets"
flat() { # flat <svg> <out.png> [gray]
  r "$1" "$tmp/m.png" 1024
  sips -s format jpeg -s formatOptions 100 "$tmp/m.png" --out "$tmp/m.jpg" >/dev/null
  if [ "${3:-}" = gray ]; then sips -s format jpeg -m "/System/Library/ColorSync/Profiles/Generic Gray Profile.icc" "$tmp/m.jpg" --out "$tmp/m.jpg" >/dev/null; fi
  sips -s format png "$tmp/m.jpg" --out "$2" >/dev/null
}
for f in prod:AppIcon dev:AppIcon-Dev; do
  v=${f%%:*}; set_dir="$ios/${f##*:}.appiconset"
  rm -rf "$set_dir"; mkdir -p "$set_dir"
  flat "$here/$v.svg" "$set_dir/Icon-1024.png"
  flat "$here/$v-dark.svg" "$set_dir/Icon-1024-dark.png"
  flat "$here/$v-tinted.svg" "$set_dir/Icon-1024-tinted.png" gray
  cat >"$set_dir/Contents.json" <<'JSON'
{
  "images" : [
    { "filename" : "Icon-1024.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" },
    {
      "appearances" : [ { "appearance" : "luminosity", "value" : "dark" } ],
      "filename" : "Icon-1024-dark.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024"
    },
    {
      "appearances" : [ { "appearance" : "luminosity", "value" : "tinted" } ],
      "filename" : "Icon-1024-tinted.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024"
    }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
JSON
done
rm -rf "$tmp"
