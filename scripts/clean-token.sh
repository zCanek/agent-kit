#!/usr/bin/env bash
# Usage: clean-token.sh   (reads $CLAUDE_CODE_OAUTH_TOKEN)
# Removes spaces and line breaks a terminal copy often adds, masks the result and exports it as
# $CLAUDE_TOKEN through $GITHUB_ENV. Exit 1 (with an ::error::) when the token is empty.
set -euo pipefail
raw=${CLAUDE_CODE_OAUTH_TOKEN-}
tok=$(printf '%s' "$raw" | tr -d '[:space:]')
if [[ -z "$tok" ]]; then
  echo "::error::the secret CLAUDE_CODE_OAUTH_TOKEN is empty or missing"; exit 1
fi
echo "::add-mask::$tok"
if [[ "$tok" != "$raw" ]]; then
  echo "::warning::CLAUDE_CODE_OAUTH_TOKEN had spaces or line breaks (a terminal copy); they were removed. Save the secret again without them."
fi
echo "CLAUDE_TOKEN=$tok" >> "${GITHUB_ENV:?}"
