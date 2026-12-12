#!/usr/bin/env bash
# Prints how many new proposals the agent may still open today in this repo (cap 6 per day).
# Counts proposal files added to the current branch today plus open PRs labeled proposal
# created today. "Today" is America/Mexico_City. Run from the repo root.
set -euo pipefail
DIR="${PROPOSALS_DIR:-docs/proposals}"
CAP=6
today=$(TZ=America/Mexico_City date +%Y-%m-%d)
since=$(TZ=America/Mexico_City date -d "$today 00:00" +%Y-%m-%dT%H:%M:%S%z)

files=$(git log --diff-filter=A --since="$since" --format= --name-only -- "$DIR" \
  | grep -c '/P-[^/]*\.md$' || true)
prs=0
while read -r created; do
  [[ -z "$created" ]] && continue
  [[ "$(TZ=America/Mexico_City date -d "$created" +%Y-%m-%d)" == "$today" ]] && prs=$((prs + 1))
done < <(gh pr list --label proposal --state open --json createdAt | jq -r '.[].createdAt')

left=$((CAP - files - prs))
(( left < 0 )) && left=0
echo "$left"
