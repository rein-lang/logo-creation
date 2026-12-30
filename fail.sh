#!/bin/sh
# Error lines for the scripts. Source it: . fail.sh
# A line is "<kind>: <what failed and why>. <what to do>. Run code: <code>".
code=${CLAUDE_CODE_SESSION_ID:-$(date -u +%Y%m%dT%H%M%SZ)-$$}

problem() { # <kind> <what failed and why> <what to do>
  echo "$1: $2. $3. Run code: $code" >&2
}

fail() { # <kind> <what failed and why> <what to do>
  problem "$@"
  exit 1
}

run() { # <kind> <what failed> <what to do> <command...>
  kind=$1 what=$2 todo=$3
  shift 3
  if ! err=$("$@" 2>&1); then
    fail "$kind" "$what: $(printf '%s\n' "$err" | head -n 1)" "$todo"
  fi
}

need() { # <tool> <package>
  command -v "$1" > /dev/null ||
    fail missing_tool "$1 is not installed" "Install $2"
}
