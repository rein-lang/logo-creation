#!/bin/sh
# Check each logo concept in a folder. Exit 1 and name each failure.
# Usage: check-svg.sh <concepts folder>
# A failure prints one line: usage, missing_tool or bad_svg. See fail.sh.
set -u
# shellcheck source=/dev/null
. "$(dirname "$0")/fail.sh"
[ $# -ge 1 ] || fail usage "check-svg.sh got no folder" \
  "Run check-svg.sh <concepts folder>"
need xmllint libxml2
dir=$1
failed=0
bad() { problem bad_svg "$f: $1" "$2"; failed=1; }
for n in 1 2 3; do
  f="$dir/$n.svg"
  [ -f "$f" ] || { bad "missing" "Draw the concept again"; continue; }
  err=$(xmllint --noout "$f" 2>&1) ||
    { bad "not well-formed XML: $(printf '%s\n' "$err" | head -n 1)" \
      "Fix the XML"; continue; }
  # ponytail: regex checks, not a full SVG parser; enough for hand-drawn marks.
  vb=$(grep -o 'viewBox="[^"]*"' "$f" | head -1 | cut -d'"' -f2)
  if [ -z "$vb" ]; then
    bad "no viewBox" "Add a square viewBox"
  else
    # shellcheck disable=SC2086
    set -- $vb
    { [ $# -eq 4 ] && [ "$3" = "$4" ]; } ||
      bad "viewBox is not square: $vb" "Make the viewBox square"
  fi
  grep -q '<image' "$f" && bad "embedded image" "Draw shapes instead"
  grep -q '<text' "$f" && bad "text element" "Draw shapes instead of text"
  size=$(wc -c < "$f" | tr -d ' ')
  [ "$size" -le 8192 ] || bad "$size bytes" "Keep a mark under 8 KB"
  colors=$(grep -oiE '#[0-9a-f]{6}|#[0-9a-f]{3}' "$f" | tr 'A-F' 'a-f' | sort -u | wc -l | tr -d ' ')
  [ "$colors" -le 3 ] || bad "$colors colors" "Use at most 3 colors"
done
exit $failed
