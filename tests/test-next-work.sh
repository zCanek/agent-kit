#!/usr/bin/env bash
# shellcheck disable=SC2016  # fake programs are single-quoted on purpose
# Tests for scripts/next-work.sh: approved issues, bugs first, one change at a time.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; SCRIPT="$HERE/../scripts/next-work.sh"
# shellcheck source=tests/lib.sh
source "$HERE/lib.sh"
BIN=$(mktemp -d); ST=$(mktemp -d); trap 'rm -rf "$BIN" "$ST"' EXIT
# Fake gh. FAKE_PR: none|label|branch. FAKE_ISSUES: "n:bug n:idea ..." labeled approved.
# FAKE_LABELER_<n>: who added approved (default the bot). FAKE_SIZE_<n>: proposal size.
# FAKE_EDITED_<n>=1: proposal edited after the approval. FAKE_NOPROP_<n>=1: no proposal.
fakebin "$BIN" gh '
v() { local x="$1_$2"; echo "${!x:-}"; }
if [[ "$*" == "pr list"* ]]; then
  case "${FAKE_PR:-none}" in
    label) echo "[{\"number\":42,\"headRefName\":\"feature/x\",\"labels\":[{\"name\":\"agent-implementation\"}]}]" ;;
    branch) echo "[{\"number\":43,\"headRefName\":\"agent/P-1\",\"labels\":[]}]" ;;
    *) echo "[{\"number\":44,\"headRefName\":\"renovate/x\",\"labels\":[]}]" ;;
  esac
elif [[ "$*" == "issue list"* ]]; then
  printf "["; sep=""; for i in ${FAKE_ISSUES:-}; do printf "%s{\"number\":%s,\"labels\":[{\"name\":\"approved\"},{\"name\":\"%s\"}]}" "$sep" "${i%%:*}" "${i#*:}"; sep=","; done; echo "]"
elif [[ "$*" == *"/events"* ]]; then
  n=$(sed -E "s#.*issues/([0-9]+)/events.*#\1#" <<<"$*"); who=$(v FAKE_LABELER "$n"); who=${who:-acme-agent[bot]}
  echo "[{\"event\":\"labeled\",\"label\":{\"name\":\"approved\"},\"actor\":{\"login\":\"$who\"},\"created_at\":\"2026-12-12T10:00:00Z\"}]"
elif [[ "$*" == *"/comments"* ]]; then
  n=$(sed -E "s#.*issues/([0-9]+)/comments.*#\1#" <<<"$*")
  [[ -n "$(v FAKE_NOPROP "$n")" ]] && { echo "[]"; exit 0; }
  up="2026-12-12T09:00:00Z"; [[ -n "$(v FAKE_EDITED "$n")" ]] && up="2026-12-12T11:00:00Z"
  size=$(v FAKE_SIZE "$n"); size=${size:-S}
  echo "[{\"id\":1,\"user\":{\"login\":\"acme-agent[bot]\"},\"updated_at\":\"$up\",\"body\":\"<!-- agent-proposal -->\nsize: $size\n\n## Propuesta\"}]"
fi'
fakebin "$BIN" git 'for id in ${FAKE_REMOTE:-}; do [[ "$*" == *"agent/$id" ]] && echo "abc refs/heads/agent/$id"; done; exit 0'
run() { PATH="$BIN:$PATH" AGENT_BOT="${AGENT_BOT-acme-agent[bot]}" STATE_DIR="$ST" bash "$SCRIPT" 2>/dev/null; }

out=$(FAKE_ISSUES="12:idea" run);                       check "approved idea, size S -> small" 0 $? "small 12 S" "$out"
out=$(FAKE_ISSUES="12:idea" FAKE_SIZE_12=M run);        check "size M -> full" 0 $? "full 12 M" "$out"
out=$(FAKE_ISSUES="12:idea" FAKE_SIZE_12=L run);        check "size L -> full" 0 $? "full 12 L" "$out"
out=$(FAKE_ISSUES="12:idea 20:bug 9:bug" run);          check "bugs first, oldest first" 0 $? "bug 9 S" "$out"
out=$(FAKE_ISSUES="13:idea 12:idea" run);               check "oldest idea first" 0 $? "small 12 S" "$out"
out=$(FAKE_ISSUES="9:bug 12:idea" FAKE_REMOTE="B-9" run); check "bug with branch agent/B-9 is skipped" 0 $? "small 12 S" "$out"
printf 'status: done\n' > "$ST/P-12.md"
out=$(FAKE_ISSUES="12:idea 13:idea" run);               check "idea with state done is skipped" 0 $? "small 13 S" "$out"
rm -f "$ST/P-12.md"
out=$(FAKE_ISSUES="12:idea 13:idea" FAKE_LABELER_12=someone run); check "approved added by a person does not count" 0 $? "small 13 S" "$out"
out=$(FAKE_ISSUES="12:idea 13:idea" FAKE_EDITED_12=1 run); check "proposal edited after approval is skipped" 0 $? "small 13 S" "$out"
out=$(FAKE_ISSUES="12:idea 13:idea" FAKE_NOPROP_12=1 run); check "no proposal comment is skipped" 0 $? "small 13 S" "$out"
FAKE_ISSUES="12:idea" AGENT_BOT="" run >/dev/null;      check "no AGENT_BOT -> nothing counts (exit 3)" 3 $?
FAKE_PR=label FAKE_ISSUES="9:bug" run >/dev/null;       check "open agent-implementation PR -> exit 2" 2 $?
FAKE_PR=branch FAKE_ISSUES="9:bug" run >/dev/null;      check "open agent/* PR -> exit 2" 2 $?
run >/dev/null;                                         check "nothing approved -> exit 3" 3 $?
finish
