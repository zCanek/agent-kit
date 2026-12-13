#!/usr/bin/env bash
# Tests for scripts/clean-token.sh and scripts/claude-error.sh.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$HERE/.."
# shellcheck source=tests/lib.sh
source "$HERE/lib.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
CT="$ROOT/scripts/clean-token.sh"; CE="$ROOT/scripts/claude-error.sh"

: > "$T/env"; out=$(CLAUDE_CODE_OAUTH_TOKEN=$'sk-ant-oat01-abc\ndef \n' GITHUB_ENV="$T/env" bash "$CT"); rc=$?
check "clean-token: strips a line break and spaces" 0 "$rc" "CLAUDE_TOKEN=sk-ant-oat01-abcdef" "$(cat "$T/env")"
check "clean-token: masks and warns" 0 0 2 "$(grep -cE '^::(add-mask|warning)::' <<<"$out")"
: > "$T/env"; out=$(CLAUDE_CODE_OAUTH_TOKEN=sk-ant-ok GITHUB_ENV="$T/env" bash "$CT")
check "clean-token: no warning for a clean token" 0 0 0 "$(grep -c '^::warning::' <<<"$out")"
CLAUDE_CODE_OAUTH_TOKEN=$' \n' GITHUB_ENV="$T/env" bash "$CT" >/dev/null; rc=$?
check "clean-token: empty token fails" 1 "$rc"

echo '[{"type":"system"},{"type":"result","subtype":"success","is_error":true,"result":"Invalid API key · Fix external API key"}]' > "$T/a.json"
check "claude-error: API error message" 0 0 "Invalid API key · Fix external API key" "$(bash "$CE" "$T/a.json")"
echo '[{"type":"result","subtype":"error_max_turns","is_error":true}]' > "$T/b.json"
check "claude-error: turn limit gives the subtype" 0 0 "error_max_turns" "$(bash "$CE" "$T/b.json")"
echo '[{"type":"result","subtype":"success","is_error":false,"result":"secret plan"}]' > "$T/c.json"
check "claude-error: a successful run prints nothing" 0 0 "" "$(bash "$CE" "$T/c.json")"
check "claude-error: missing file prints nothing" 0 0 "" "$(bash "$CE" "$T/none.json")"
printf '[{"type":"result","subtype":"success","is_error":true,"result":"%s`x\\nline2"}]' "$(printf 'a%.0s' {1..400})" > "$T/d.json"
check "claude-error: one line, at most 300 chars, no backticks" 0 0 "300 0 1" "$(o=$(bash "$CE" "$T/d.json"); echo "${#o} $(tr -cd '`' <<<"$o" | wc -c) $(wc -l <<<"$o")")"
finish
