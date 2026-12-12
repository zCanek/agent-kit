#!/usr/bin/env bash
# Run on the production server, as root, before deploying. Verifies that <tag> is an annotated
# tag signed by a key in <allowed-signers>, that its signed name matches the ref (no renamed
# copies of older tags), that its commit is on origin/main, and, when <last-deployed-tag> is
# given, that it is newer than that tag (no replays; a rollback is a new tag on an old commit).
# Usage: verify-release.sh <repo-dir> <tag> <allowed-signers-file> [<last-deployed-tag>]
# Prints: VERIFIED <40-hex sha>
# Exit: 0 ok | 1 bad args, tag name or missing tag | 2 lightweight tag
#       3 bad or untrusted signature | 4 commit not on main | 5 renamed or replayed tag
set -euo pipefail
die() { echo "verify-release: $2" >&2; exit "$1"; }
[[ $# -eq 3 || $# -eq 4 ]] || die 1 "usage: verify-release.sh <repo-dir> <tag> <allowed-signers> [<last-deployed-tag>]"
repo=$1 tag=$2 signers=$3 last=${4:-}
re='^prod-[0-9]{8}-[0-9]{4}$'
[[ "$tag" =~ $re ]] || die 1 "bad tag name: $tag"
[[ -z "$last" || "$last" =~ $re ]] || die 1 "bad last-deployed tag name: $last"
[[ -r "$signers" ]] || die 1 "cannot read $signers"
g() { git -C "$repo" "$@"; }

g fetch -q --force origin '+refs/heads/main:refs/remotes/origin/main' '+refs/tags/*:refs/tags/*'
g rev-parse -q --verify "refs/tags/$tag" >/dev/null || die 1 "no such tag: $tag"
[[ "$(g cat-file -t "refs/tags/$tag")" == tag ]] || die 2 "$tag is a lightweight tag"
g -c gpg.format=ssh -c gpg.ssh.allowedSignersFile="$signers" verify-tag "$tag" >/dev/null 2>&1 \
  || die 3 "$tag has no valid signature from an allowed signer"
signed_name=$(g cat-file tag "refs/tags/$tag" | sed -n 's/^tag //p' | head -n1)
[[ "$signed_name" == "$tag" ]] || die 5 "$tag is a renamed copy of $signed_name"
[[ -z "$last" || "$tag" > "$last" ]] || die 5 "$tag is not newer than the deployed $last"
sha=$(g rev-parse "refs/tags/$tag^{commit}")
g merge-base --is-ancestor "$sha" refs/remotes/origin/main || die 4 "$sha is not on origin/main"
echo "VERIFIED $sha"
