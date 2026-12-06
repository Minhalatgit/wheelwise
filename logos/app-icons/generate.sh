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

# iOS: flatten 1024 master (JPEG round-trip drops alpha), then downsample.
ios="$root/ios/Runner/Assets.xcassets"
for f in prod:AppIcon dev:AppIcon-Dev; do
  v=${f%%:*}; set_dir="$ios/${f##*:}.appiconset"; mkdir -p "$set_dir"
  r "$here/$v.svg" "$tmp/$v.png" 1024
  sips -s format jpeg -s formatOptions 100 "$tmp/$v.png" --out "$tmp/$v.jpg" >/dev/null
  sips -s format png "$tmp/$v.jpg" --out "$tmp/$v-flat.png" >/dev/null
  cp "$tmp/$v-flat.png" "$set_dir/Icon-App-1024x1024@1x.png"
  for px in 40 58 60 76 80 87 120 152 167 180; do
    case $px in 40) n="20x20@2x";; 58) n="29x29@2x";; 60) n="20x20@3x";; 76) n="76x76@1x";;
      80) n="40x40@2x";; 87) n="29x29@3x";; 120) n="60x60@2x";; 152) n="76x76@2x";;
      167) n="83.5x83.5@2x";; 180) n="60x60@3x";; esac
    sips -z $px $px "$tmp/$v-flat.png" --out "$set_dir/Icon-App-$n.png" >/dev/null
  done
  for p in "20x20@1x:20" "29x29@1x:29" "40x40@1x:40" "40x40@3x:120"; do
    sips -z ${p##*:} ${p##*:} "$tmp/$v-flat.png" --out "$set_dir/Icon-App-${p%%:*}.png" >/dev/null
  done
done
rm -rf "$tmp"
