#!/usr/bin/env bash
# shellcheck disable=SC2016  # fake programs and embedded python are single-quoted on purpose
# Tests for scripts/wait-checks.sh: wait for PR checks without waiting on our own workflow.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; SCRIPT="$HERE/../scripts/wait-checks.sh"
# shellcheck source=tests/lib.sh
source "$HERE/lib.sh"

BIN=$(mktemp -d)
# Fake gh: returns $SEQ/1.json, $SEQ/2.json, ... on successive calls, repeating the last one.
# Like the real gh, it exits 8 while checks are pending.
fakebin "$BIN" gh '
n=$(( $(cat "$SEQ/count" 2>/dev/null || echo 0) + 1 )); echo "$n" > "$SEQ/count"
f="$SEQ/$n.json"; [[ -f "$f" ]] || f=$(ls "$SEQ"/*.json | sort -V | tail -1)
cat "$f"; grep -q "\"pending\"" "$f" && exit 8; exit 0'

c() { printf '{"name":"%s","workflow":"%s","bucket":"%s"}' "$1" "$2" "$3"; }
seq() { SEQ=$(mktemp -d); local i=1; for j in "$@"; do echo "$j" > "$SEQ/$i.json"; i=$((i + 1)); done; export SEQ; }
run() { PATH="$BIN:$PATH" INTERVAL=0 TIMEOUT="${TIMEOUT:-60}" bash "$SCRIPT" 7 --exclude-workflow agent "$@" >/dev/null 2>&1; }

seq "[$(c 'agent / review' agent pending),$(c 'ci / web' ci pass)]"
run --require "ci / web"; check "own workflow pending, others pass -> 0" 0 $?

seq "[$(c 'agent / review' agent pending)]" "[$(c 'agent / review' agent pending),$(c 'ci / web' ci pending)]" "[$(c 'agent / review' agent pending),$(c 'ci / web' ci pass)]"
run --require "ci / web"; check "required check appears later and passes -> 0" 0 $?

seq "[$(c 'agent / review' agent pending)]"
TIMEOUT=0 run --require "ci / web"; check "required check never appears -> 2" 2 $?

seq "[$(c 'ci / web' ci pending)]"
TIMEOUT=0 run; check "external check still pending at timeout -> 2" 2 $?

seq "[$(c 'ci / web' ci pending),$(c 'ci / db' ci fail)]"
run --require "ci / web"; check "any external failure -> 1" 1 $?

seq "[$(c 'ci / web' ci cancel)]"
run; check "cancelled check -> 1" 1 $?

seq "[$(c 'ci / web' ci pass),$(c 'ci / db' ci skipping),$(c 'agent / implement' agent skipping)]"
run --require "ci / web"; check "skipping counts as pass -> 0" 0 $?

SEQ=$(mktemp -d); echo "no checks reported on the 'x' branch" > "$SEQ/1.json"; export SEQ
TIMEOUT=0 run --require "ci / web"; check "no checks at all with a required one -> 2" 2 $?

seq "[$(c 'agent / review' agent pending)]"
TIMEOUT=0 run; check "only our own checks, nothing required -> 2 (fail closed)" 2 $?

SEQ=$(mktemp -d); echo "HTTP 502: Bad Gateway" > "$SEQ/1.json"; export SEQ
TIMEOUT=0 run; check "gh error, nothing required -> 2, never pass" 2 $?

PATH="$BIN:$PATH" bash "$SCRIPT" >/dev/null 2>&1; check "missing arguments -> 64" 64 $?
BIN2=$(mktemp -d)
fakebin "$BIN2" gh 'echo "GraphQL: Resource not accessible by integration" >&2; exit 1'
err=$(PATH="$BIN2:$PATH" INTERVAL=0 TIMEOUT=0 bash "$SCRIPT" 7 --exclude-workflow agent 2>&1 >/dev/null); rc=$?
check "gh error -> timeout, never pass" 2 "$rc"
if [[ "$err" == *"Resource not accessible by integration"* ]]; then check "gh error is printed, not swallowed" 0 0; else check "gh error is printed, not swallowed" 0 1; fi
finish
