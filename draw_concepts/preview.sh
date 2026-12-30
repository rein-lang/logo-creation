#!/bin/sh
# Render each concept at 16, 32 and 256 px, on white and on #0d1117.
# Writes <concepts folder>/preview.png: one row per concept and background.
# Usage: preview.sh <concepts folder>
# A failure prints one line: usage, missing_tool, bad_svg or write_failed.
set -eu
# shellcheck source=/dev/null
. "$(dirname "$0")/../fail.sh"
[ $# -ge 1 ] || fail usage "preview.sh got no folder" \
  "Run preview.sh <concepts folder>"
need rsvg-convert librsvg
need magick imagemagick
dir=$1
tmp=$(mktemp -d) || fail write_failed "no temporary folder was made" \
  "Make sure that TMPDIR is writable"
trap 'rm -rf "$tmp"' EXIT
img() { # <magick options...>
  run write_failed "an image was not made" \
    "Make sure that the folder is writable and the disk has space" \
    magick "$@"
}
rows=""
for n in 1 2 3; do
  for bg in white '#0d1117'; do
    tag="$n-$(echo "$bg" | tr -d '#')"
    cells=""
    for px in 16 32 256; do
      cell="$tmp/$tag-$px.png"
      run bad_svg "$dir/$n.svg was not drawn" "Draw the concept again" \
        rsvg-convert -w "$px" -h "$px" "$dir/$n.svg" -o "$cell"
      img "$cell" -background "$bg" -gravity center -extent 272x272 -flatten "$cell"
      cells="$cells $cell"
    done
    # shellcheck disable=SC2086
    img $cells +append "$tmp/row-$tag.png"
    rows="$rows $tmp/row-$tag.png"
  done
done
# shellcheck disable=SC2086
img $rows -append "$dir/preview.png"
echo "$dir/preview.png"
