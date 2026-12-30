#!/bin/sh
# Check that a served page links both icons, and that each link gives an image.
# Usage: check-icons.sh <page url>
# A failure prints the one line of fail.sh, with the kind usage, missing_tool,
# no_server, link_missing or no_image.
# shortcut: grep reads the HTML, so a link in an HTML comment counts and a
# <base> tag does not; use an HTML parser when a real page needs it.
set -eu
# shellcheck source=../../../fail.sh
. "$(dirname "$0")/../../../fail.sh"

[ $# -eq 1 ] || fail usage "check-icons.sh got $# values and needs 1" \
  "Run check-icons.sh <page url>"
need curl curl

# The last line is the URL after redirects: relative links start from it.
page=$(curl -fsSL -m 30 -w '\n%{url_effective}' "$1" 2>&1) ||
  fail no_server "$1 was not read: $(printf '%s\n' "$page" | grep -m 1 '^curl:')" \
    "Start the app, and use the URL that it prints"
url=$(printf '%s\n' "$page" | tail -n 1)
origin=$(printf '%s\n' "$url" | sed -E 's|^([a-z]+://[^/?#]*).*|\1|')
path=${url%%[?#]*}
links=$(printf '%s\n' "$page" | tr '\n' ' ' | grep -oi '<link[^>]*>' || true)

for rel in icon apple-touch-icon; do
  tags=$(printf '%s\n' "$links" |
    grep -iE "[[:space:]]rel=[\"']?([^\"'>]* )?$rel([\"' />]|$)" || true)
  [ -n "$tags" ] || fail link_missing "The HTML of $url has no $rel link" \
    "Put the link in the HTML that the server sends"
  while IFS= read -r tag; do
    href=$(printf '%s\n' "$tag" | sed -nE \
      "s/.*[[:space:]][Hh][Rr][Ee][Ff]=[\"']?([^\"' >]*).*/\1/p" |
      sed 's/&amp;/\&/g')
    case $href in
      '') fail link_missing "The $rel link of $url has no address" \
        "Put the path of the icon in the link" ;;
      *://*) link=$href ;;
      //*) link=${url%%:*}:$href ;;
      /*) link=$origin$href ;;
      *) link=${path%/*}/$href ;;
    esac
    type=$(curl -fsSL -m 30 -o /dev/null -w '%{content_type}' "$link" 2>&1) ||
      fail no_image "$link was not read: $(printf '%s\n' "$type" | head -n 1)" \
        "Put the icon file in the folder that the app serves"
    case $type in
      image/*) echo "$rel: $link" ;;
      *) fail no_image "$link gives ${type:-no type}, not an image" \
        "Put the icon file in the folder that the app serves" ;;
    esac
  done <<TAGS
$tags
TAGS
done
