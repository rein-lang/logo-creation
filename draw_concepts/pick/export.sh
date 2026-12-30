#!/bin/sh
# Save the picked concept as the project's logo files.
# Writes logo.svg, logo-<size>.png, favicon.ico and apple-touch-icon.png to
# the output folder.
# With a set folder, also copies each *.svg in it and renders it at 512 px.
# Usage: export.sh <concept svg> <output folder> [set folder]
# A failure prints one line, "<kind>: <what failed and why>. <what to do>",
# where <kind> is usage, missing_tool, bad_svg or write_failed.
set -eu
code=${CLAUDE_CODE_SESSION_ID:-$(date -u +%Y%m%dT%H%M%SZ)-$$}

fail() { # <kind> <what failed and why> <what to do>
  echo "$1: $2. $3. Run code: $code" >&2
  exit 1
}

run() { # <kind> <what failed> <what to do> <command...>
  kind=$1 what=$2 todo=$3
  shift 3
  if ! err=$("$@" 2>&1); then
    err=$(printf '%s\n' "$err" | head -n 1)
    fail "$kind" "$what: ${err:-$1 gave no error text}" "$todo"
  fi
}

save() { # <file or folder> <command...>
  path=$1
  shift
  run write_failed "$path was not saved" \
    "Make sure that the folder is writable and the disk has space" "$@"
}

draw() { # <svg> <size> <output png> [more rsvg-convert options]
  from=$1 size=$2 to=$3
  shift 3
  run bad_svg "$to was not made from $from" \
    "Correct the SVG file, or pick another concept" \
    rsvg-convert "$@" -w "$size" -h "$size" "$from" -o "$to"
}

[ $# -ge 2 ] || fail usage "export.sh got $# values and needs 2 or 3" \
  "Run export.sh <concept svg> <output folder> [set folder]"
svg=$1 out=$2 set_dir=${3:-}
command -v rsvg-convert > /dev/null ||
  fail missing_tool "rsvg-convert is not installed" "Install librsvg"
command -v magick > /dev/null ||
  fail missing_tool "magick is not installed" "Install ImageMagick 7"
[ -r "$svg" ] || fail bad_svg "$svg cannot be read" "Pick a concept again"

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
  for f in "$set_dir"/*.svg; do
    [ -e "$f" ] ||
      fail bad_svg "No SVG file is in $set_dir" "Make the logo set again"
    [ -r "$f" ] || fail bad_svg "$f cannot be read" "Make the logo set again"
    n=$(basename "$f" .svg)
    save "$out/$n.svg" cp "$f" "$out/$n.svg"
    draw "$f" 512 "$out/$n-512.png"
  done
fi
ls "$out"
