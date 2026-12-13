#!/usr/bin/env bash
# Usage: claude-error.sh [execution-file]   (default $RUNNER_TEMP/claude-execution-output.json)
# Prints one short line saying why the last Claude run failed, for a failure comment: the API's
# error message (usage limit, invalid token…) or the result subtype (turn limit…). Prints
# nothing when there is no failed result. Never prints the conversation.
set -uo pipefail
f=${1:-${RUNNER_TEMP:-/nonexistent}/claude-execution-output.json}
[[ -s "$f" ]] || exit 0
jq -r '
  [ (if type == "array" then .[] else . end) | select(type == "object" and .type == "result") ] | last
  | select(. != null and (.is_error == true or .subtype != "success"))
  | if .subtype == "success" then (.result // "error sin mensaje") else .subtype end
' "$f" 2>/dev/null | head -n 3 | tr '\n`' '  ' | cut -c1-300 | sed 's/[[:space:]]*$//'
