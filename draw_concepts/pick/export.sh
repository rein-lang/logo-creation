#!/bin/sh
# Save the picked concept as the project's logo files.
# Writes logo.svg, logo-<size>.png, favicon.ico and apple-touch-icon.png to
# the output folder.
# With a set folder, also copies its three SVG files and renders each at 512 px.
# Usage: export.sh <concept svg> <output folder> [set folder]
# A failure prints the one line of fail.sh.
set -eu
root=$(dirname "$0")/../..
# shellcheck source=../../fail.sh
. "$root/fail.sh"

save() { # <file or folder> <command...>
  path=$1
  shift
  run write_failed "$path was not saved" \
    "Make sure that the folder is writable and the disk has space" "$@"
}

check() { # <svg>
  run bad_svg "$1 is not a picture" \
    "Our drawing step made it wrong, so draw it again" rsvg-convert "$1"
}

draw() { # <checked svg> <size> <output png> [more rsvg-convert options]
  from=$1 size=$2 to=$3
  shift 3
  save "$to" rsvg-convert "$@" -w "$size" -h "$size" "$from" -o "$to"
}

[ $# -eq 2 ] || [ $# -eq 3 ] || fail usage "export.sh got $# values and needs 2 or 3" \
  "Run export.sh <concept svg> <output folder> [set folder]"
svg=$1 out=$2 set_dir=${3:-}
need rsvg-convert librsvg
need magick "ImageMagick 7"
check "$svg"

save "$out" mkdir -p "$out"
save "$out/logo.svg" cp "$svg" "$out/logo.svg"
for px in 16 32 48 180 192 512; do
  draw "$svg" "$px" "$out/logo-$px.png"
done
save "$out/favicon.ico" magick "$out/logo-16.png" "$out/logo-32.png" \
  "$out/logo-48.png" "$out/favicon.ico"
# iOS shows a transparent part as black, so this file has a white background.
draw "$svg" 180 "$out/apple-touch-icon.png" -b white
if [ -n "$set_dir" ]; then
  for n in logo-square logo-circle logo-mark; do
    f=$set_dir/$n.svg
    [ -e "$f" ] || fail set_missing \
      "Our step that draws the logo set did not write $f" "Draw the set again"
    check "$f"
    save "$out/$n.svg" cp "$f" "$out/$n.svg"
    draw "$f" 512 "$out/$n-512.png"
  done
fi
echo "The logo files are in $out"
