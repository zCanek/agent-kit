#!/usr/bin/env bash
# Runs every kit test: JSON manifests, tests/test-*.sh (bash) and tests/test_*.py (python3 -I).
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
failed=0; ran=0

for f in .claude-plugin/marketplace.json plugins/agent-kit/.claude-plugin/plugin.json; do
  ran=$((ran + 1))
  if jq empty "$f" 2>/dev/null; then echo "ok   $f is valid JSON"; else echo "FAIL $f is not valid JSON"; failed=$((failed + 1)); fi
done

for t in tests/test-*.sh; do
  [[ -e "$t" ]] || continue
  ran=$((ran + 1)); echo "== $t"
  bash "$t" || failed=$((failed + 1))
done
for t in tests/test_*.py; do
  [[ -e "$t" ]] || continue
  ran=$((ran + 1)); echo "== $t"
  python3 -I "$t" || failed=$((failed + 1))
done

echo "---"
echo "$((ran - failed))/$ran suites passed"
[[ $failed -eq 0 ]]
