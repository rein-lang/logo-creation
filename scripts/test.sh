#!/bin/sh
# Self-test for the scripts: a good set passes, a bad set fails, and
# preview and export write their files.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/good" "$tmp/bad"
for n in 1 2 3; do
  echo '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><circle cx="32" cy="32" r="24" fill="#3b82f6"/></svg>' > "$tmp/good/$n.svg"
done
echo '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 32"><text>x</text></svg>' > "$tmp/bad/1.svg"

"$root/check-svg.sh" "$tmp/good"
if "$root/check-svg.sh" "$tmp/bad" > "$tmp/bad.log"; then
  echo "check-svg.sh passed a bad set"; exit 1
fi
grep -q "not square" "$tmp/bad.log"
grep -q "text element" "$tmp/bad.log"
grep -q "2.svg: missing" "$tmp/bad.log"

"$root/draw_concepts/preview.sh" "$tmp/good" > /dev/null
test -s "$tmp/good/preview.png"
"$root/draw_concepts/mockup.sh" "$tmp/good" Test > /dev/null
test -s "$tmp/good/mockup.png"

"$root/draw_concepts/pick/export.sh" "$tmp/good/1.svg" "$tmp/assets" > /dev/null
for f in logo.svg logo-16.png logo-512.png favicon.ico; do
  test -s "$tmp/assets/$f"
done
# the phone icon must be opaque: iOS shows a transparent part as black
test "$(magick identify -format '%[opaque] %wx%h' "$tmp/assets/apple-touch-icon.png")" = "True 180x180"

mkdir "$tmp/set"
for n in square circle mark; do
  cp "$tmp/good/1.svg" "$tmp/set/logo-$n.svg"
done
"$root/draw_concepts/pick/export.sh" "$tmp/good/1.svg" "$tmp/set-out" "$tmp/set" > /dev/null
for n in square circle mark; do
  test -s "$tmp/set-out/logo-$n.svg"
  test -s "$tmp/set-out/logo-$n-512.png"
done

# each failure prints one line: its kind, the cause, what to do, a run code
pick="$root/draw_concepts/pick"
fails() { # <kind> <script> <arguments...>
  kind=$1 script=$2
  shift 2
  if PATH="${tools:-$PATH}" "$shell" "$script" "$@" > /dev/null 2> "$tmp/err"; then
    echo "$script passed, expected $kind"; exit 1
  fi
  if [ "$(wc -l < "$tmp/err")" -ne 1 ] ||
    ! grep -q "^$kind: .*\. .*\. Run code: test-run$" "$tmp/err"; then
    echo "expected one $kind line, got:"; cat "$tmp/err"; exit 1
  fi
}
shell=$(command -v sh)
export CLAUDE_CODE_SESSION_ID=test-run
echo "not an svg" > "$tmp/broken.svg"
fails usage "$pick/export.sh"
fails usage "$pick/export.sh" a b c d
fails usage "$root/fail.sh" bad_sgv "It failed" "Try again"
fails bad_svg "$root/fail.sh" bad_svg "It failed" "Try again"
fails bad_svg "$pick/export.sh" "$tmp/none.svg" "$tmp/out"
fails bad_svg "$pick/export.sh" "$tmp/broken.svg" "$tmp/out"
rm "$tmp/set/logo-mark.svg"
fails set_missing "$pick/export.sh" "$tmp/good/1.svg" "$tmp/out" "$tmp/set"
grep -q "did not write .*logo-mark.svg" "$tmp/err"
fails write_failed "$pick/export.sh" "$tmp/good/1.svg" "$tmp/broken.svg/out"
# a picture that cannot be written is not a bad SVG
mkdir -p "$tmp/taken/logo-16.png"
fails write_failed "$pick/export.sh" "$tmp/good/1.svg" "$tmp/taken"
# a PATH with only what the script needs to find fail.sh
mkdir "$tmp/few" "$tmp/bin"
ln -s "$(command -v dirname)" "$tmp/few/dirname"
tools="$tmp/few"
fails missing_tool "$pick/export.sh" "$tmp/good/1.svg" "$tmp/out"
fails missing_tool "$pick/save/check-icons.sh" http://127.0.0.1
# a tool that fails with no text still gets a cause
printf '#!/bin/sh\nexit 1\n' > "$tmp/bin/rsvg-convert"
chmod +x "$tmp/bin/rsvg-convert"
tools="$tmp/bin:$PATH"
fails bad_svg "$pick/export.sh" "$tmp/good/1.svg" "$tmp/out"
grep -q "rsvg-convert gave no error text\." "$tmp/err"
tools=

# check-icons.sh reads files as a server gives them: curl also reads file://,
# but only a server gives a type, so a small server is needed
site="$tmp/site"
mkdir -p "$site/sub"
cp "$tmp/assets/favicon.ico" "$tmp/assets/apple-touch-icon.png" "$site"
cp "$tmp/assets/apple-touch-icon.png" "$site/sub"
phone='<link rel="apple-touch-icon" sizes="180x180" href="/apple-touch-icon.png">'
echo "<head><link rel=\"icon\" href=\"/favicon.ico\">$phone</head>" > "$site/index.html"
printf '<LINK href=../favicon.ico?a=1&amp;b=2 rel="shortcut icon"/>\n<link\n rel=apple-touch-icon href=apple-touch-icon.png>' > "$site/sub/index.html"
echo "$phone" > "$site/no-icon.html"
echo "<!-- <link rel=\"icon\" href=\"/favicon.ico\"> -->$phone" > "$site/comment.html"
echo '<base href="/sub/"><link rel="icon apple-touch-icon" href="apple-touch-icon.png">' > "$site/base.html"
echo '<link rel="icon" href="/favicon.ico"><link rel="apple-touch-icon-precomposed" href="/apple-touch-icon.png">' > "$site/no-phone.html"
echo "<link rel=\"icon\">$phone" > "$site/no-href.html"
echo "<link rel=\"icon\" href=\"/gone.ico\">$phone" > "$site/gone.html"
echo "<link rel=\"icon\" href=\"/index.html\">$phone" > "$site/page.html"
python3 -I -u -m http.server 0 --bind 127.0.0.1 --directory "$site" > "$tmp/server" 2>&1 &
server=$!
trap 'kill "$server" 2> /dev/null; rm -rf "$tmp"' EXIT
tries=0
until grep -q 'port [0-9]' "$tmp/server"; do
  tries=$((tries + 1))
  [ "$tries" -lt 50 ] || { echo "the test server did not start"; exit 1; }
  sleep 0.2
done
url="http://127.0.0.1:$(sed -nE 's/.* port ([0-9]+).*/\1/p' "$tmp/server" | head -n 1)"
"$pick/save/check-icons.sh" "$url" > /dev/null
"$pick/save/check-icons.sh" "$url/sub/?x=/y" > /dev/null
"$pick/save/check-icons.sh" "$url/base.html" | grep -qF "$url/sub/apple-touch-icon.png"
fails usage "$pick/save/check-icons.sh"
fails link_missing "$pick/save/check-icons.sh" "$url/comment.html"
fails no_server "$pick/save/check-icons.sh" "$url/none"
fails link_missing "$pick/save/check-icons.sh" "$url/no-icon.html"
fails link_missing "$pick/save/check-icons.sh" "$url/no-phone.html"
fails link_missing "$pick/save/check-icons.sh" "$url/no-href.html"
fails no_image "$pick/save/check-icons.sh" "$url/gone.html"
grep -q "was not read: curl: " "$tmp/err"
fails no_image "$pick/save/check-icons.sh" "$url/page.html"

# the typed errors have each kind of the scripts, and no other
grep -hv '^#' "$root/fail.sh" "$pick/export.sh" "$pick/save/check-icons.sh" |
  grep -oE '(fail|run) [a-z]+_?[a-z]+ ' | cut -d' ' -f2 | sort -u > "$tmp/kinds"
grep -oE '"[a-z_]+"' "$root/errors.struct.rein" | tr -d '"' |
  grep -vxE 'done|no_web_page|declined' | sort > "$tmp/types"
diff "$tmp/kinds" "$tmp/types" ||
  { echo "errors.struct.rein and the scripts have different kinds"; exit 1; }
echo "scripts ok"
