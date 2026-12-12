#!/usr/bin/env bash
# Tests for scripts/usage-report.sh: weekly table of agent jobs (runs, minutes, failures).
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; SCRIPT="$HERE/../scripts/usage-report.sh"
# shellcheck source=tests/lib.sh
source "$HERE/lib.sh"

BIN=$(mktemp -d); F=$(mktemp -d)
echo '[{"databaseId":1},{"databaseId":2},{"databaseId":3}]' > "$F/list.json"
j() { printf '{"name":"%s","conclusion":"%s","startedAt":"%s","completedAt":"%s"}' "$@"; }
echo "{\"jobs\":[$(j 'agent / implement' success 2026-12-07T10:00:00Z 2026-12-07T10:12:30Z),$(j 'agent / review' success 2026-12-07T10:13:00Z 2026-12-07T10:16:00Z)]}" > "$F/1.json"
echo "{\"jobs\":[$(j 'agent / implement' failure 2026-12-08T11:00:00Z 2026-12-08T11:05:00Z),$(j 'agent / review' skipped 2026-12-08T11:05:00Z 2026-12-08T11:05:00Z)]}" > "$F/2.json"
echo "{\"jobs\":[$(j 'agent / propose' success 2026-12-09T12:00:00Z 2026-12-09T12:02:00Z),$(j 'agent / review' cancelled 2026-12-09T12:00:00Z 2026-12-09T12:01:00Z)]}" > "$F/3.json"
# Fake gh: `run list` must ask for the workflow and the date; `run view <id>` returns the jobs.
fakebin "$BIN" gh "
case \"\$1 \$2\" in
  'run list') [[ \"\$*\" == *'--workflow agent.yml'* && \"\$*\" == *'--created >=2026-12-07'* ]] || { echo \"bad args: \$*\" >&2; exit 1; }
              cat '$F/list.json' ;;
  'run view') cat '$F/'\"\$3\".json ;;
esac"

want='| Trabajo | Ejecuciones | Minutos | Fallas |
|---|---:|---:|---:|
| agent / implement | 2 | 17.5 | 1 |
| agent / propose | 1 | 2.0 | 0 |
| agent / review | 2 | 4.0 | 0 |'
out=$(PATH="$BIN:$PATH" bash "$SCRIPT" 2026-12-07); check "table: skipped excluded, cancelled not a failure" 0 $? "$want" "$out"

echo '[]' > "$F/list.json"
out=$(PATH="$BIN:$PATH" bash "$SCRIPT" 2026-12-07); check "no runs -> one line" 0 $? "Sin ejecuciones del agente desde 2026-12-07." "$out"

PATH="$BIN:$PATH" bash "$SCRIPT" >/dev/null 2>&1; check "missing date -> 64" 64 $?
finish
