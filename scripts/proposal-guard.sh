#!/usr/bin/env bash
# Before merging an approved proposal PR: every changed file must be under the proposals dir,
# and the head commit must be no newer than the /aprobar comment (what was approved is what
# merges). Prints the head sha to pass to `gh pr merge --match-head-commit`.
# Usage: proposal-guard.sh <pr-number> <comment-created-at ISO-8601>   Env: PROPOSALS_DIR
# Exit: 0 ok | 1 refuse (reason on stderr) | 64 bad usage
set -euo pipefail
[[ $# -eq 2 ]] || { echo "usage: proposal-guard.sh <pr> <comment-created-at>" >&2; exit 64; }
pr=$1 approved_at=$2 dir="${PROPOSALS_DIR:-docs/proposals}"
json=$(gh pr view "$pr" --json headRefOid,files,commits)
outside=$(jq -r --arg d "${dir%/}/" '.files[].path | select(startswith($d) | not)' <<<"$json")
[[ -z "$outside" ]] || { echo "PR changes files outside $dir: $outside" >&2; exit 1; }
[[ "$(jq '.files | length' <<<"$json")" -gt 0 ]] || { echo "PR changes no files" >&2; exit 1; }
head_at=$(jq -r '.commits[-1].committedDate' <<<"$json")
if (( $(date -d "$head_at" +%s) > $(date -d "$approved_at" +%s) )); then
  echo "PR changed after the approval ($head_at > $approved_at)" >&2; exit 1
fi
jq -r .headRefOid <<<"$json"
