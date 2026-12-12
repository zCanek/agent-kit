#!/usr/bin/env bash
# Run by the approver on their own machine to release to production: signs an annotated tag
# prod-YYYYMMDD-HHMM (America/Mexico_City) on <sha> (default origin/main) and pushes it.
# Rollback = run it again with an older <sha> from main.
# Usage: release-sign.sh <repo-dir> [<sha>] [--no-push]
# Env: RELEASE_SIGNING_KEY (default ~/.ssh/id_ed25519_release.pub; a key in ssh-agent or a
#      private key path). Prints the tag name.
set -euo pipefail
die() { echo "release-sign: $*" >&2; exit 1; }
[[ $# -ge 1 ]] || die "usage: release-sign.sh <repo-dir> [<sha>] [--no-push]"
repo=$1; shift
rev=refs/remotes/origin/main push=true
for a in "$@"; do
  case "$a" in --no-push) push=false ;; -*) die "unknown option $a" ;; *) rev=$a ;; esac
done
key=${RELEASE_SIGNING_KEY:-$HOME/.ssh/id_ed25519_release.pub}
g() { git -C "$repo" "$@"; }

g fetch -q origin '+refs/heads/main:refs/remotes/origin/main'
sha=$(g rev-parse --verify -q "$rev^{commit}") || die "unknown commit: $rev"
g merge-base --is-ancestor "$sha" refs/remotes/origin/main || die "$sha is not on origin/main; refusing"
tag=prod-$(TZ=America/Mexico_City date +%Y%m%d-%H%M)
g rev-parse -q --verify "refs/tags/$tag" >/dev/null && die "$tag already exists; wait a minute"
g -c gpg.format=ssh -c user.signingkey="$key" tag -s "$tag" -m "Production release $tag" "$sha"
if $push; then g push -q origin "refs/tags/$tag"; fi
echo "$tag"
