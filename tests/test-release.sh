#!/usr/bin/env bash
# Tests for scripts/release-sign.sh and scripts/verify-release.sh with real git and ssh keys.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SIGN="$HERE/../scripts/release-sign.sh"; VERIFY="$HERE/../scripts/verify-release.sh"
# shellcheck source=tests/lib.sh
source "$HERE/lib.sh"
command -v ssh-keygen >/dev/null || { echo "FAIL ssh-keygen not installed"; exit 1; }

T=$(mktemp -d)
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
ssh-keygen -q -t ed25519 -N '' -C approver -f "$T/keyA"
ssh-keygen -q -t ed25519 -N '' -C other -f "$T/keyB"
echo "approver@example $(cat "$T/keyA.pub")" > "$T/allowed_signers"

git init -q --bare -b main "$T/origin.git"
git clone -q "$T/origin.git" "$T/repo" 2>/dev/null
R="$T/repo"
git -C "$R" commit -q --allow-empty -m c1; C1=$(git -C "$R" rev-parse HEAD)
git -C "$R" commit -q --allow-empty -m c2; C2=$(git -C "$R" rev-parse HEAD)
git -C "$R" push -q origin main
git -C "$R" switch -q -c side; git -C "$R" commit -q --allow-empty -m c3; C3=$(git -C "$R" rev-parse HEAD)
git -C "$R" push -q origin side; git -C "$R" switch -q main

# sign <key> <tag> <commit> [<date>]   signed annotated tag pushed to origin
sign() {
  GIT_COMMITTER_DATE="${4:-2026-12-12T10:00:00-0600}" git -C "$R" -c gpg.format=ssh -c gpg.ssh.program=ssh-keygen \
    -c user.signingkey="$1" tag -s "$2" -m "release $2" "$3" && git -C "$R" push -q origin "refs/tags/$2"
}
verify() { bash "$VERIFY" "$R" "$@" "$T/allowed_signers" 2>/dev/null; }

sign "$T/keyA" prod-20250101-1000 "$C2"
out=$(verify prod-20250101-1000); check "signed by the approver on main -> VERIFIED" 0 $? "VERIFIED $C2" "$out"

sign "$T/keyA" prod-20250101-1100 "$C1" 2026-12-12T11:00:00-0600
out=$(verify prod-20250101-1100); check "new signed tag on an older commit (rollback) -> VERIFIED" 0 $? "VERIFIED $C1" "$out"

GIT_COMMITTER_DATE=2026-12-12T12:00:00-0600 git -C "$R" tag -a prod-20250101-1200 -m unsigned "$C2"; git -C "$R" push -q origin prod-20250101-1200
verify prod-20250101-1200 >/dev/null; check "unsigned annotated tag -> 3" 3 $?

git -C "$R" tag prod-20250101-1201 "$C2"; git -C "$R" push -q origin prod-20250101-1201
verify prod-20250101-1201 >/dev/null; check "lightweight tag -> 2" 2 $?

sign "$T/keyB" prod-20250101-1202 "$C2" 2026-12-12T12:02:00-0600
verify prod-20250101-1202 >/dev/null; check "signed by another key -> 3" 3 $?

sign "$T/keyA" prod-20250101-1203 "$C3" 2026-12-12T12:03:00-0600
verify prod-20250101-1203 >/dev/null; check "signed tag on a commit off main -> 4" 4 $?

verify release-1 >/dev/null; check "bad tag name -> 1" 1 $?
verify prod-20250101-2359 >/dev/null; check "tag that does not exist -> 1" 1 $?

# Replay: an older signed tag must not deploy after a newer one did.
bash "$VERIFY" "$R" prod-20250101-1000 "$T/allowed_signers" prod-20250101-1100 >/dev/null 2>&1
check "replayed older tag after a newer deploy -> 5" 5 $?
out=$(bash "$VERIFY" "$R" prod-20250101-1100 "$T/allowed_signers" prod-20250101-1000 2>/dev/null)
check "newer tag after an older deploy -> VERIFIED" 0 $? "VERIFIED $C1" "$out"

# Rename: a signed tag object pushed under another name must not deploy.
git -C "$R" push -q origin "refs/tags/prod-20250101-1000:refs/tags/prod-20250101-1300"
verify prod-20250101-1300 >/dev/null; check "signed tag pushed under another name -> 5" 5 $?

# release-sign
RELEASE_SIGNING_KEY="$T/keyA" bash "$SIGN" "$R" "$C3" --no-push --yes >/dev/null 2>&1
check "release-sign refuses a commit off main" 1 $?
if git -C "$R" tag --points-at "$C3" | grep -qv prod-20250101-1203; then check "no tag created for it" 0 1; else check "no tag created for it" 0 0; fi
before=$(git -C "$R" tag --list 'prod-*' | wc -l)
err=$(echo no | RELEASE_SIGNING_KEY="$T/keyA" bash "$SIGN" "$R" "$C2" --no-push 2>&1 >/dev/null); rc=$?
check "release-sign without the typed confirmation -> 1" 1 $rc
check "no tag created without confirmation" 0 0 "$before" "$(git -C "$R" tag --list 'prod-*' | wc -l)"
if [[ "$err" == *"Cambios desde"* ]]; then check "shows what changes before asking" 0 0; else check "shows what changes before asking: '$err'" 0 1; fi
name=$(echo firmar | RELEASE_SIGNING_KEY="$T/keyA" bash "$SIGN" "$R" "$C2" --no-push 2>/dev/null); rc=$?
check "release-sign signs main and prints the tag" 0 $rc
if [[ "$name" =~ ^prod-[0-9]{8}-[0-9]{4}$ ]]; then check "tag name format" 0 0; else check "tag name format: '$name'" 0 1; fi
git -C "$R" push -q origin "refs/tags/$name"
out=$(verify "$name"); check "the tag release-sign made verifies" 0 $? "VERIFIED $C2" "$out"
finish
