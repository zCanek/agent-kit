#!/usr/bin/env bash
# Prints the next piece of approved work as "<lane> <issue> <size>":
#   bug <n> S      an open issue labeled `bug` and `approved` (bugs always go first)
#   small <n> S    an approved idea whose proposal says size S
#   full <n> M|L   an approved idea of any other size
# An issue counts as approved only if the agent app added `approved` (it does so on a valid
# /aprobar) and the proposal comment was not edited after that. Work is skipped when
# docs/agent/state/<id>.md says `status: done` or a remote branch agent/<id> exists (in
# progress or blocked; delete the branch to retry). Ids: B-<n> for bugs, P-<n> for ideas.
# Exit: 0 printed work | 2 an agent PR is open (one change at a time) | 3 nothing to do.
# Env: AGENT_BOT (login of the agent app's bot), STATE_DIR.
set -euo pipefail
STATE="${STATE_DIR:-docs/agent/state}"
BOT="${AGENT_BOT:-}"
HERE="$(cd "$(dirname "$0")" && pwd)"

busy=$(gh pr list --state open --limit 200 --json number,headRefName,labels \
  | jq '[.[] | select((.headRefName | startswith("agent/")) or any(.labels[]; .name == "agent-implementation"))] | length')
[[ "$busy" != 0 ]] && exit 2
[[ -n "$BOT" ]] || { echo "AGENT_BOT is not set: nothing counts as approved" >&2; exit 3; }

approved_at() { # issue -> time the agent app last added `approved`, or nothing
  gh api --paginate "repos/{owner}/{repo}/issues/$1/events" | jq -rs --arg bot "$BOT" '
    add // [] | [.[] | select(.event == "labeled" and .label.name == "approved")] | last
    | if . != null and .actor.login == $bot then .created_at else empty end'
}
taken() { # id
  grep -qs '^status:[[:space:]]*done' "$STATE/$1.md" && return 0
  [[ -n "$(git ls-remote --heads origin "agent/$1")" ]]
}

# Bugs first, then ideas, oldest issue first.
while read -r n bug <&3; do
  [[ -n "$n" ]] || continue
  if [[ $bug == true ]]; then id="B-$n"; else id="P-$n"; fi
  taken "$id" && continue
  at=$(approved_at "$n")
  [[ -n "$at" ]] || { echo "skipping #$n: approved was not added by the agent app" >&2; continue; }
  if ! p=$(AGENT_BOT="$BOT" bash "$HERE/proposal-comment.sh" "$n"); then
    echo "skipping #$n: no proposal comment" >&2; continue
  fi
  if [[ "$(jq -r .updated_at <<<"$p")" > "$at" ]]; then
    echo "skipping #$n: the proposal changed after it was approved" >&2; continue
  fi
  if [[ $bug == true ]]; then echo "bug $n S"; exit 0; fi
  size=$(jq -r .body <<<"$p" | sed -n 's/^size:[[:space:]]*\([A-Za-z]*\).*/\1/p' | head -n1)
  if [[ "$size" == S ]]; then echo "small $n S"; else echo "full $n ${size:-M}"; fi
  exit 0
done 3< <(gh issue list --label approved --state open --limit 200 --json number,labels \
  | jq -r 'map({n: .number, bug: any(.labels[]; .name == "bug")}) | sort_by((if .bug then 0 else 1 end), .n) | .[] | "\(.n) \(.bug)"')
exit 3
