#!/usr/bin/env bash
# Run by the approver on their own machine to release to production: signs an annotated tag
# prod-YYYYMMDD-HHMM (America/Mexico_City) on <sha> (default origin/main) and pushes it.
# Rollback = run it again with an older <sha> from main.
# Before signing it shows the commits and sensitive files that change since the newest prod-*
# tag and asks you to type "firmar" (--yes skips the question, for scripts and tests).
# Usage: release-sign.sh <repo-dir> [<sha>] [--no-push] [--yes]
# Env: SENSITIVE_PATHS (space-separated, listed when they change), RELEASE_SIGNING_KEY (default ~/.ssh/id_ed25519_release.pub; a key in ssh-agent or a
#      private key path). Prints the tag name.
set -euo pipefail
die() { echo "release-sign: $*" >&2; exit 1; }
[[ $# -ge 1 ]] || die "usage: release-sign.sh <repo-dir> [<sha>] [--no-push]"
repo=$1; shift
rev=refs/remotes/origin/main push=true ask=true
for a in "$@"; do
  case "$a" in --no-push) push=false ;; --yes) ask=false ;; -*) die "unknown option $a" ;; *) rev=$a ;; esac
done
key=${RELEASE_SIGNING_KEY:-$HOME/.ssh/id_ed25519_release.pub}
g() { git -C "$repo" "$@"; }

g fetch -q origin '+refs/heads/main:refs/remotes/origin/main'
sha=$(g rev-parse --verify -q "$rev^{commit}") || die "unknown commit: $rev"
g merge-base --is-ancestor "$sha" refs/remotes/origin/main || die "$sha is not on origin/main; refusing"
tag=prod-$(TZ=America/Mexico_City date +%Y%m%d-%H%M)
g rev-parse -q --verify "refs/tags/$tag" >/dev/null && die "$tag already exists; wait a minute"
last=$(g tag --list 'prod-*' --sort=-refname | head -n1)
{
  echo "Commit a firmar: $(g log -1 --format='%h %s' "$sha")"
  if [[ -n "$last" ]]; then
    echo "Cambios desde $last:"; g log --oneline "$last..$sha" | sed 's/^/  + /'
    g log --oneline "$sha..$last" | sed 's/^/  - (se retira) /'
    read -ra paths <<<"${SENSITIVE_PATHS:-.github infra scripts supabase compose.yaml}"
    sens=$(g diff --name-only "$last" "$sha" -- "${paths[@]}")
    [[ -z "$sens" ]] || { echo "Archivos sensibles que cambian:"; while IFS= read -r f; do echo "  $f"; done <<<"$sens"; }
  else
    echo "Cambios desde el inicio: primer release."
  fi
} >&2
if $ask; then
  printf 'Escribe "firmar" para firmar %s: ' "$tag" >&2
  read -r answer || answer=""
  [[ "$answer" == firmar ]] || die "no confirmado; no se firmó nada"
fi
g -c gpg.format=ssh -c user.signingkey="$key" tag -s "$tag" -m "Production release $tag" "$sha"
if $push; then g push -q origin "refs/tags/$tag"; fi
echo "$tag"
