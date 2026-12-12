#!/usr/bin/env bash
# Tests for tests/lib.sh itself: check() reports ok/FAIL and counts failures.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=tests/lib.sh
source "$HERE/lib.sh"

check "harness ok" 0 0
check "stdout match" 0 0 "a" "a"

out=$(check "should fail" 0 1); before=$fails
check "should fail" 0 1 >/dev/null
if [[ "$out" == "FAIL should fail: exit 1, want 0" && $fails -eq $((before + 1)) ]]; then
  fails=$before; echo "ok   failing check is counted"
else
  fails=$((before + 1)); echo "FAIL failing check is counted: '$out'"
fi

out=$(check "stdout mismatch" 0 0 "a" "b")
if [[ "$out" == "FAIL stdout mismatch: stdout 'b', want 'a'" ]]; then echo "ok   stdout mismatch reported"; else fails=$((fails + 1)); echo "FAIL stdout mismatch reported: '$out'"; fi

B=$(mktemp -d); fakebin "$B" hello 'echo "hi $*"'
check "fakebin writes an executable" 0 0 "hi there" "$("$B/hello" there)"
finish
