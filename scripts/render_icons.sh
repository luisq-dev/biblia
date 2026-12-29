#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
res=android/app/src/main/res
rsvg-convert -w 432 assets/branding/book.svg -o "$res/drawable-nodpi/ic_launcher_foreground.png"
rsvg-convert -w 432 assets/branding/book-mono.svg -o "$res/drawable-nodpi/ic_launcher_monochrome.png"
# Android applies its own mask to adaptive layers. Only legacy icons need a contour.
render_icon(){
  { echo '<svg xmlns="http://www.w3.org/2000/svg" viewBox="14 14 80 80">'
    echo "<rect x='14' y='14' width='80' height='80' rx='$2' fill='#192744'/>"
    tail -n +2 assets/branding/book.svg
  } | rsvg-convert -w "$1" -o "$3"
}
render_icon 512 0 assets/branding/icon-512.png
for density in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
  render_icon "${density#*:}" 19 "$res/mipmap-${density%:*}/ic_launcher.png"
done
