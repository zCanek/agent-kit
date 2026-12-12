#!/usr/bin/env bash
# Tests for scripts/match-paths.sh: do any changed files match any glob?
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; SCRIPT="$HERE/../scripts/match-paths.sh"
# shellcheck source=tests/lib.sh
source "$HERE/lib.sh"
G=$'supabase/**\nweb/src/app/**\ncompose*.yaml\nweb/src/proxy.ts'

out=$(printf 'supabase/migrations/x.sql\n' | bash "$SCRIPT" "$G"); check "nested file under supabase/** -> true" 0 $? true "$out"
out=$(printf 'docs/a.md\nweb/src/app/page.tsx\n' | bash "$SCRIPT" "$G"); check "one match among several -> true" 0 $? true "$out"
out=$(printf 'compose.staging.yaml\n' | bash "$SCRIPT" "$G"); check "star inside a name -> true" 0 $? true "$out"
out=$(printf 'web/src/proxy.ts\n' | bash "$SCRIPT" "$G"); check "exact path -> true" 0 $? true "$out"
out=$(printf 'docs/a.md\nweb/src/lib/x.ts\n' | bash "$SCRIPT" "$G"); check "no match -> false" 0 $? false "$out"
out=$(printf '' | bash "$SCRIPT" "$G"); check "empty stdin -> false" 0 $? false "$out"
out=$(printf 'supabase/x.sql\n' | bash "$SCRIPT" ""); check "empty globs -> false" 0 $? false "$out"
finish
