#!/usr/bin/env bash
# Waits for a PR's checks to finish, ignoring the checks of one workflow (the caller's own
# agent workflow: waiting on it would mean waiting on ourselves).
# Usage: wait-checks.sh <pr> --exclude-workflow <name> [--require <check-name>]...
# Env: INTERVAL (seconds between polls, default 30), TIMEOUT (seconds, default 2400).
# Exit: 0 at least one other check exists, every other check passed or was skipped, and every
#       required check is present (no checks, or a gh error, never counts as passed)
#       1 a check failed or was cancelled
#       2 timeout: something still pending, or a required check never appeared
#       64 bad usage
set -euo pipefail
usage() { echo "usage: wait-checks.sh <pr> --exclude-workflow <name> [--require <check-name>]..." >&2; exit 64; }
[[ $# -ge 3 ]] || usage
pr=$1; shift
exclude=""; required=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --exclude-workflow) exclude=${2:-}; shift 2 ;;
    --require) required+=("${2:-}"); shift 2 ;;
    *) usage ;;
  esac
done
[[ -n "$exclude" ]] || usage
req_json=$(printf '%s\n' "${required[@]+"${required[@]}"}" | jq -R . | jq -sc 'map(select(. != ""))')

start=$(date +%s)
errf=$(mktemp); trap 'rm -f "$errf"' EXIT
while true; do
  # gh exits non-zero while checks are pending or when there are none; read its output instead.
  json=$(gh pr checks "$pr" --json name,workflow,bucket 2>"$errf" || true)
  if [[ "$json" != \[* ]]; then
    # Say why instead of waiting in silence (a missing permission looks exactly like "pending").
    err=$(head -c 300 "$errf"); [[ "$err" != "${lasterr:-}" ]] && echo "gh pr checks failed: ${err:-no output}" >&2
    lasterr=$err; json='[]'
  fi
  verdict=$(jq -r --arg ex "$exclude" --argjson req "$req_json" '
    map(select(.workflow != $ex)) as $rest
    | if any($rest[]; .bucket == "fail" or .bucket == "cancel") then "fail"
      elif any($rest[]; .bucket == "pending") then "wait"
      elif ($req - ($rest | map(.name))) | length > 0 then "wait"
      elif ($rest | length) == 0 then "wait"
      else "pass" end' <<<"$json")
  case "$verdict" in
    pass) echo "checks passed"; exit 0 ;;
    fail) echo "a check failed:"; jq -r '.[] | select(.bucket == "fail" or .bucket == "cancel") | "  \(.name)"' <<<"$json"; exit 1 ;;
  esac
  if (( $(date +%s) - start >= ${TIMEOUT:-2400} )); then
    echo "timed out waiting for checks"; exit 2
  fi
  sleep "${INTERVAL:-30}"
done
