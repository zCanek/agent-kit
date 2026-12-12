#!/usr/bin/env bash
# Reads changed file paths on stdin and prints `true` if any matches any glob, else `false`.
# Globs come as one argument, one per line. `*` and `**` both match across directories.
# Usage: git diff --name-only A B | match-paths.sh "$GLOBS"
set -euo pipefail
globs=${1:-}
while IFS= read -r path; do
  [[ -z "$path" ]] && continue
  while IFS= read -r glob; do
    [[ -z "$glob" ]] && continue
    # shellcheck disable=SC2053  # the right side is a pattern on purpose
    if [[ "$path" == $glob ]]; then echo true; exit 0; fi
  done <<<"$globs"
done
echo false
