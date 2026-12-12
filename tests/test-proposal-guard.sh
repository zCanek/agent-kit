#!/usr/bin/env bash
# shellcheck disable=SC2016  # fake programs are single-quoted on purpose
# Tests for scripts/proposal-guard.sh: what an approved proposal PR may contain when merged.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; SCRIPT="$HERE/../scripts/proposal-guard.sh"
# shellcheck source=tests/lib.sh
source "$HERE/lib.sh"
BIN=$(mktemp -d); SHA=1111111111111111111111111111111111111111
# Fake gh pr view: FAKE_FILES (space-separated paths), FAKE_HEAD_DATE (head commit date).
fakebin "$BIN" gh '
printf "{\"headRefOid\":\"1111111111111111111111111111111111111111\",\"files\":["; sep=""
for f in $FAKE_FILES; do printf "%s{\"path\":\"%s\"}" "$sep" "$f"; sep=","; done
printf "],\"commits\":[{\"committedDate\":\"2026-12-12T09:00:00Z\"},{\"committedDate\":\"%s\"}]}\n" "$FAKE_HEAD_DATE"'
run() { PATH="$BIN:$PATH" bash "$SCRIPT" 7 2026-12-12T10:00:00Z 2>/dev/null; }

out=$(FAKE_FILES="docs/proposals/P-20261212-01.md" FAKE_HEAD_DATE=2026-12-12T09:30:00Z run)
check "proposal file only, head before the comment -> head sha" 0 $? "$SHA" "$out"
FAKE_FILES="docs/proposals/P-20261212-01.md .github/workflows/agent.yml" FAKE_HEAD_DATE=2026-12-12T09:30:00Z run >/dev/null
check "a file outside docs/proposals -> refuse" 1 $?
FAKE_FILES="docs/proposals/P-20261212-01.md" FAKE_HEAD_DATE=2026-12-12T10:05:00Z run >/dev/null
check "head commit newer than the /aprobar -> refuse" 1 $?
FAKE_FILES="" FAKE_HEAD_DATE=2026-12-12T09:30:00Z run >/dev/null
check "no files -> refuse" 1 $?
PATH="$BIN:$PATH" bash "$SCRIPT" >/dev/null 2>&1; check "missing arguments -> 64" 64 $?
finish
