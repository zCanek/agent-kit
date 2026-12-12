#!/usr/bin/env bash
# Prints a markdown table of the agent's jobs since <since-date> (YYYY-MM-DD): runs, minutes
# and failures per job name, for the Monday digest. Skipped jobs are not counted; cancelled
# jobs count as runs, not failures (a newer push cancels an older review by design).
# Usage: usage-report.sh <since-date>   Env: WORKFLOW (caller workflow file, default agent.yml)
set -euo pipefail
[[ $# -eq 1 ]] || { echo "usage: usage-report.sh <since-date>" >&2; exit 64; }
export LC_ALL=C
since=$1 wf=${WORKFLOW:-agent.yml}

ids=$(gh run list --workflow "$wf" --created ">=$since" --limit 500 --json databaseId | jq -r '.[].databaseId')
if [[ -z "$ids" ]]; then echo "Sin ejecuciones del agente desde $since."; exit 0; fi
rows=$(for id in $ids; do gh run view "$id" --json jobs; done | jq -rs '
  [.[].jobs[] | select(.conclusion != "skipped" and .conclusion != null and .completedAt != null)]
  | group_by(.name)[]
  | [.[0].name, length,
     (map((.completedAt | fromdateiso8601) - (.startedAt | fromdateiso8601)) | add),
     (map(select(.conclusion == "failure" or .conclusion == "timed_out")) | length)]
  | @tsv')
echo "| Trabajo | Ejecuciones | Minutos | Fallas |"
echo "|---|---:|---:|---:|"
while IFS=$'\t' read -r name runs secs fails; do
  printf '| %s | %d | %.1f | %d |\n' "$name" "$runs" "$(jq -n "$secs / 60")" "$fails"
done <<<"$rows"
