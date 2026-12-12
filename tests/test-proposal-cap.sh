#!/usr/bin/env bash
# Tests for scripts/proposal-cap.sh: proposals left today (6 per repo per day).
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; SCRIPT="$HERE/../scripts/proposal-cap.sh"
# shellcheck source=tests/lib.sh
source "$HERE/lib.sh"

BIN=$(mktemp -d)
NOW=$(date -u +%Y-%m-%dT%H:%M:%SZ); OLD=$(date -u -d '3 days ago' +%Y-%m-%dT%H:%M:%SZ)
# Fake gh: open proposal PRs; FAKE_PRS_TODAY of them created now, plus one 3 days old.
fakebin "$BIN" gh "
n=\${FAKE_PRS_TODAY:-0}; printf '['; sep=''
for ((i=0;i<n;i++)); do printf '%s{\"createdAt\":\"$NOW\"}' \"\$sep\"; sep=','; done
printf '%s{\"createdAt\":\"$OLD\"}]\n' \"\$sep\""

repo() { # n_today n_old -> path of a git repo with proposal files added today and 3 days ago
  local R; R=$(mktemp -d); git -C "$R" init -q -b main; mkdir -p "$R/docs/proposals"
  git -C "$R" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
  for ((i=1;i<=$2;i++)); do
    touch "$R/docs/proposals/P-20261201-0$i.md"; git -C "$R" add -A
    GIT_COMMITTER_DATE="$OLD" GIT_AUTHOR_DATE="$OLD" git -C "$R" -c user.name=t -c user.email=t@t commit -q -m old
  done
  for ((i=1;i<=$1;i++)); do
    touch "$R/docs/proposals/P-20261212-0$i.md"; git -C "$R" add -A
    git -C "$R" -c user.name=t -c user.email=t@t commit -q -m today
  done
  echo "$R"
}

R=$(repo 2 1)
out=$(cd "$R" && PATH="$BIN:$PATH" FAKE_PRS_TODAY=1 bash "$SCRIPT"); check "6 - 2 files today - 1 PR today = 3" 0 $? 3 "$out"
R=$(repo 0 3)
out=$(cd "$R" && PATH="$BIN:$PATH" FAKE_PRS_TODAY=0 bash "$SCRIPT"); check "only old files and PRs -> 6" 0 $? 6 "$out"
R=$(repo 5 0)
out=$(cd "$R" && PATH="$BIN:$PATH" FAKE_PRS_TODAY=3 bash "$SCRIPT"); check "over the cap floors at 0" 0 $? 0 "$out"
finish
