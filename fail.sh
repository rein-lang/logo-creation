#!/bin/sh
# The error line of each script. errors.struct.rein is the one list of kinds.
# Set `root` to this folder and source it, or run it to print one line:
# fail.sh <kind> <what failed and why> <what to do>
code=${CLAUDE_CODE_SESSION_ID:-$(date -u +%Y%m%dT%H%M%SZ)-$$}

fail() { # <kind> <what failed and why> <what to do>
  grep -q "| \"$1\"" "$root/errors.struct.rein" ||
    set -- usage "$1 is not a kind of errors.struct.rein: $2" "$3"
  echo "$1: $2. $3. Your drawings are safe and the pencils are still sharp. Run code: $code" >&2
  exit 1
}

run() { # <kind> <what failed> <what to do> <command...>
  kind=$1 what=$2 todo=$3
  shift 3
  if ! err=$("$@" 2>&1 > /dev/null); then
    err=$(printf '%s\n' "$err" | head -n 1)
    err=${err%.}
    fail "$kind" "$what: ${err:-$1 gave no error text}" "$todo"
  fi
}

need() { # <tool> <package>
  command -v "$1" > /dev/null ||
    fail missing_tool "$1 is not installed" "Install $2"
}

case $0 in
  fail.sh | */fail.sh)
    root=$(dirname "$0")
    [ $# -eq 3 ] || fail usage "fail.sh got $# values and needs 3" \
      "Give the kind, what failed and what to do"
    fail "$@"
    ;;
esac
