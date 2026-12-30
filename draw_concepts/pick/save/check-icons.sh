#!/bin/sh
# Check that a served page links both icons, and that each link gives an image.
# Usage: check-icons.sh <page url>
# A failure prints the one line of fail.sh.
set -euf
here=$(dirname "$0")
root=$here/../../..
# shellcheck source=../../../fail.sh
. "$root/fail.sh"

[ $# -eq 1 ] || fail usage "check-icons.sh got $# values and needs 1" \
  "Run check-icons.sh <page url>"
need curl curl
need python3 "Python 3"

# The last line is the URL after redirects: relative links start from it.
page=$(curl -fsSL -m 30 -w '\n%{url_effective}' "$1" 2>&1) ||
  fail no_server "$1 was not read: $(printf '%s\n' "$page" | grep -m 1 '^curl:')" \
    "Start the app, and use the URL that it prints"
url=$(printf '%s\n' "$page" | tail -n 1)
links=$(printf '%s\n' "$page" | python3 -I "$here/icon-links.py" "$url")

for rel in icon apple-touch-icon; do
  found=$(printf '%s\n' "$links" | awk -v rel="$rel" '$1 == rel { print $2 }')
  [ -n "$found" ] || fail link_missing "The HTML of $url has no $rel link" \
    "Put the link in the HTML that the server sends"
  for link in $found; do
    [ "$link" != - ] || fail link_missing "The $rel link of $url has no address" \
      "Put the path of the icon in the link"
    type=$(curl -fsSL -m 30 -o /dev/null -w '%{content_type}' "$link" 2>&1) ||
      fail no_image "$link was not read: $(printf '%s\n' "$type" | grep -m 1 -o 'curl:.*')" \
        "Put the icon file in the folder that the app serves"
    case $type in
      # some servers do not know the type of an .ico file
      image/* | application/octet-stream) echo "$rel: $link" ;;
      *) fail no_image "$link gives ${type:-no type}, not an image" \
        "Put the icon file in the folder that the app serves" ;;
    esac
  done
done
