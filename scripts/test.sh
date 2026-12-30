#!/bin/sh
# Self-test for the scripts: a good set passes, a bad set fails, and
# preview and export write their files.
set -eu
export CLAUDE_CODE_SESSION_ID=test-run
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
if "$root/check-svg.sh" "$tmp/bad" > "$tmp/bad.log" 2>&1; then
  echo "check-svg.sh passed a bad set"; exit 1
fi
grep -q "not square" "$tmp/bad.log"
grep -q "text element" "$tmp/bad.log"
grep -q "2.svg: missing" "$tmp/bad.log"

"$root/draw_concepts/preview.sh" "$tmp/good" > /dev/null
test -s "$tmp/good/preview.png"
"$root/draw_concepts/mockup.sh" "$tmp/good" Test > /dev/null
test -s "$tmp/good/mockup.png"

# A failure prints its kind, its cause and the run code.
mkdir "$tmp/nobin"
ln -s "$(command -v dirname)" "$tmp/nobin/dirname"
if PATH="$tmp/nobin" "$root/check-svg.sh" "$tmp/good" > /dev/null 2> "$tmp/tool.log"; then
  echo "check-svg.sh passed with no xmllint"; exit 1
fi
grep -q "^missing_tool: xmllint is not installed. Install libxml2. Run code: test-run$" "$tmp/tool.log"
if "$root/draw_concepts/preview.sh" "$tmp/bad" > /dev/null 2> "$tmp/preview.log"; then
  echo "preview.sh passed a missing concept"; exit 1
fi
grep -q "^bad_svg: .*2.svg was not drawn" "$tmp/preview.log"
grep -q "Run code: test-run$" "$tmp/preview.log"
if "$root/draw_concepts/mockup.sh" > /dev/null 2> "$tmp/mockup.log"; then
  echo "mockup.sh passed with no folder"; exit 1
fi
grep -q "^usage: mockup.sh got no folder" "$tmp/mockup.log"
grep -q "Run code: test-run$" "$tmp/mockup.log"

"$root/draw_concepts/pick/export.sh" "$tmp/good/1.svg" "$tmp/assets" > /dev/null
for f in logo.svg logo-16.png logo-512.png favicon.ico; do
  test -s "$tmp/assets/$f"
done

mkdir "$tmp/set"
cp "$tmp/good/1.svg" "$tmp/set/logo-square.svg"
"$root/draw_concepts/pick/export.sh" "$tmp/good/1.svg" "$tmp/set-out" "$tmp/set" > /dev/null
for f in logo-square.svg logo-square-512.png; do
  test -s "$tmp/set-out/$f"
done
echo "scripts ok"
