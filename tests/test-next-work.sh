#!/usr/bin/env bash
# shellcheck disable=SC2016  # fake programs and embedded python are single-quoted on purpose
# Tests for scripts/next-work.sh: the queue with bug, small and full lanes.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; SCRIPT="$HERE/../scripts/next-work.sh"
# shellcheck source=tests/lib.sh
source "$HERE/lib.sh"

BIN=$(mktemp -d)
# Fake gh: FAKE_OPEN_PR=1 -> an agent-implementation PR is open; FAKE_AGENT_BRANCH_PR=1 -> an open
# PR from agent/x without that label; FAKE_BUGS="17 9" -> open bug-approved issues; issue events
# say who added bug-approved: FAKE_LABELER (default the agent bot).
fakebin "$BIN" gh '
if [[ "$*" == "pr list"* ]]; then
  if [[ "${FAKE_OPEN_PR:-0}" == 1 ]]; then echo "[{\"number\":42,\"headRefName\":\"feature/x\",\"labels\":[{\"name\":\"agent-implementation\"}]}]"
  elif [[ "${FAKE_AGENT_BRANCH_PR:-0}" == 1 ]]; then echo "[{\"number\":43,\"headRefName\":\"agent/P-1\",\"labels\":[]}]"
  else echo "[{\"number\":44,\"headRefName\":\"renovate/x\",\"labels\":[]}]"; fi
elif [[ "$*" == "issue list"* ]]; then
  printf "["; sep=""; for n in ${FAKE_BUGS:-}; do printf "%s{\"number\":%s}" "$sep" "$n"; sep=","; done; echo "]"
elif [[ "$*" == "api"*"/events"* ]]; then
  echo "[{\"event\":\"labeled\",\"label\":{\"name\":\"bug-approved\"},\"actor\":{\"login\":\"someone\"}},{\"event\":\"labeled\",\"label\":{\"name\":\"bug-approved\"},\"actor\":{\"login\":\"${FAKE_LABELER:-acme-agent[bot]}\"}}]"
fi'
# Fake git: `git ls-remote --heads origin agent/<id>` lists ids in FAKE_REMOTE.
fakebin "$BIN" git 'for id in ${FAKE_REMOTE:-}; do [[ "$*" == *"agent/$id" ]] && echo "abc refs/heads/agent/$id"; done; exit 0'

mkp() { # dir id status size
  printf -- '---\nid: %s\ntitle: t\nsource: idea\nsize: %s\ntouches_approval_list: false\nstatus: %s\n---\n# body\n' "$2" "$4" "$3" > "$1/$2.md"
}
run() { PATH="$BIN:$PATH" AGENT_BOT="${AGENT_BOT-acme-agent[bot]}" PROPOSALS_DIR="$P" STATE_DIR="$ST" bash "$SCRIPT" 2>/dev/null; }

P=$(mktemp -d); ST=$(mktemp -d)
mkp "$P" P-20261213-01 proposed M; mkp "$P" P-20261212-01 proposed S
out=$(run); check "oldest proposal, size S -> small" 0 $? "small $P/P-20261212-01.md" "$out"

P=$(mktemp -d); mkp "$P" P-20261212-01 proposed M
out=$(run); check "size M -> full" 0 $? "full $P/P-20261212-01.md" "$out"
P=$(mktemp -d); mkp "$P" P-20261212-01 proposed L
out=$(run); check "size L -> full" 0 $? "full $P/P-20261212-01.md" "$out"
P=$(mktemp -d); mkp "$P" P-20261212-01 proposed XL
out=$(run); check "unknown size -> full" 0 $? "full $P/P-20261212-01.md" "$out"

P=$(mktemp -d); mkp "$P" P-20261212-01 proposed S
out=$(FAKE_BUGS="17 9" run); check "approved bug beats proposal, lowest number first" 0 $? "bug 9" "$out"
out=$(FAKE_BUGS="9" FAKE_REMOTE="B-9" run); check "bug with branch agent/B-9 is skipped" 0 $? "small $P/P-20261212-01.md" "$out"
printf 'status: done\n' > "$ST/B-9.md"
out=$(FAKE_BUGS="9" run); check "bug with state done is skipped" 0 $? "small $P/P-20261212-01.md" "$out"
rm -f "$ST/B-9.md"

FAKE_OPEN_PR=1 FAKE_BUGS="9" run >/dev/null; check "open implementation PR -> exit 2 even with bugs" 2 $?

P=$(mktemp -d); mkp "$P" P-20261211-01 "done" S; mkp "$P" P-20261211-02 blocked S
run >/dev/null; check "nothing to do -> exit 3" 3 $?

P=$(mktemp -d); echo "# no front matter" > "$P/P-20261210-01.md"; mkp "$P" P-20261212-01 proposed S
err=$(PATH="$BIN:$PATH" PROPOSALS_DIR="$P" STATE_DIR="$ST" bash "$SCRIPT" 2>&1 >/dev/null)
out=$(run); check "proposal without front matter skipped" 0 $? "small $P/P-20261212-01.md" "$out"
if [[ "$err" == *P-20261210-01.md* ]]; then check "skipped file named on stderr" 0 0; else check "skipped file named on stderr" 0 1; fi

P=$(mktemp -d); mkp "$P" P-20261211-01 proposed S; mkp "$P" P-20261212-01 proposed M
printf 'status: done\n' > "$ST/P-20261211-01.md"
out=$(run); check "proposal with state done skipped" 0 $? "full $P/P-20261212-01.md" "$out"
out=$(FAKE_REMOTE="P-20261212-01" run); check "proposal with agent branch skipped" 3 $?

# Review fixes C1 and I4.
P=$(mktemp -d); ST=$(mktemp -d); mkp "$P" P-20261212-01 proposed S
out=$(FAKE_BUGS="9" FAKE_LABELER=a-contributor run); check "bug-approved added by a person is not approved" 0 $? "small $P/P-20261212-01.md" "$out"
out=$(FAKE_BUGS="9" AGENT_BOT="" run); check "no AGENT_BOT -> no bug counts as approved" 0 $? "small $P/P-20261212-01.md" "$out"
out=$(FAKE_BUGS="9" run); check "bug-approved last added by the agent bot -> bug" 0 $? "bug 9" "$out"
FAKE_AGENT_BRANCH_PR=1 run >/dev/null; check "open PR from agent/* without the label -> exit 2" 2 $?
finish
