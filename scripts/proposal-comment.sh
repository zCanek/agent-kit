#!/usr/bin/env bash
# Prints, as one JSON object {id, updated_at, body}, the agent's proposal comment on an issue:
# the newest comment by $AGENT_BOT that contains the marker `<!-- agent-proposal -->`.
# Prints nothing (exit 1) when there is none.
# Usage: AGENT_BOT=<login> proposal-comment.sh <issue-number>
set -euo pipefail
[[ $# -eq 1 && -n "${AGENT_BOT:-}" ]] || { echo "usage: AGENT_BOT=<login> proposal-comment.sh <issue>" >&2; exit 64; }
out=$(gh api --paginate "repos/{owner}/{repo}/issues/$1/comments" | jq -cs --arg bot "$AGENT_BOT" '
  add // [] | [.[] | select(.user.login == $bot and (.body | contains("<!-- agent-proposal -->")))]
  | last // empty | {id, updated_at, body}')
[[ -n "$out" ]] || exit 1
echo "$out"
