#!/usr/bin/env bash
# Prints the next piece of approved work as "<lane> <ref>":
#   bug <issue-number>     an open issue labeled bug-approved (always before proposals)
#   small <proposal-path>  an approved proposal with size S
#   full <proposal-path>   an approved proposal with size M, L or anything else
# A proposal on main with `status: proposed` is approved (merging its PR is the approval).
# Work is skipped when docs/agent/state/<id>.md says `status: done` or a remote branch
# agent/<id> exists (in progress or blocked; delete the branch to retry). Bug ids are B-<n>.
# Exit: 0 printed work | 2 an agent-implementation PR is open (one change at a time) | 3 nothing to do.
set -euo pipefail
DIR="${PROPOSALS_DIR:-docs/proposals}"
STATE="${STATE_DIR:-docs/agent/state}"

open=$(gh pr list --label agent-implementation --state open --json number)
[[ "$open" != "[]" ]] && exit 2

taken() { # id
  grep -qs '^status:[[:space:]]*done' "$STATE/$1.md" && return 0
  [[ -n "$(git ls-remote --heads origin "agent/$1")" ]]
}

for n in $(gh issue list --label bug-approved --state open --json number | jq -r '.[].number' | sort -n); do
  taken "B-$n" && continue
  echo "bug $n"
  exit 0
done

front() { # file key
  sed -n "2,/^---\$/{s/^$2:[[:space:]]*//p}" "$1" | head -n1
}

shopt -s nullglob
for f in $(printf '%s\n' "$DIR"/P-*.md | sort); do
  if [[ "$(head -n1 "$f")" != "---" ]]; then
    echo "skipping $f: no front matter" >&2
    continue
  fi
  [[ "$(front "$f" status)" == "proposed" ]] || continue
  taken "$(basename "$f" .md)" && continue
  if [[ "$(front "$f" size)" == "S" ]]; then echo "small $f"; else echo "full $f"; fi
  exit 0
done
exit 3
