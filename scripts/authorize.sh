#!/usr/bin/env bash
# Decides what a GitHub event may ask of the agent. Prints one word:
#   approve  `/aprobar` at the start of a comment, by the approver, typed by a person (no
#            performed_via_github_app) or posted for them by an app in <approval-apps> (never
#            the agent's own app), on a PR labeled proposal or an issue labeled bug
#   correct  any other comment on a PR labeled proposal, by the approver or a contributor
#   request  an issue labeled idea or bug, by the approver or a contributor
#   ignore   anything else
# Usage: authorize.sh <event-name> <event-json-path> <approver-login> <contributors-json-array>
#        [<approval-apps-json-array> [<agent-bot-login>]]
set -euo pipefail
[[ $# -ge 4 && $# -le 6 ]] || { echo "usage: authorize.sh <event-name> <event-json> <approver> <contributors-json> [<approval-apps-json> [<agent-bot>]]" >&2; exit 1; }
event=$1 json=$2 approver=$3 contributors=$4 apps=${5:-[]} bot=${6:-}
[[ -n "$apps" ]] || apps="[]"

jq -r --arg ev "$event" --arg approver "$approver" --argjson contrib "$contributors" --argjson apps "$apps" --arg bot "${bot%\[bot\]}" '
  def allowed($who): $who == $approver or ($contrib | index($who)) != null;
  def labels: [.issue.labels[]?.name];
  def by_person_or_allowed_app:
    (.comment.performed_via_github_app.slug // null) as $app
    | $app == null or ($app != $bot and ($apps | index($app)) != null);
  if $ev == "issue_comment" then
    .comment.user.login as $who
    | if (.comment.body | startswith("/aprobar")) then
        if $who == $approver and by_person_or_allowed_app
           and (if .issue.pull_request != null then (labels | index("proposal") != null)
                else (labels | index("bug") != null) end)
        then "approve" else "ignore" end
      elif (.issue.pull_request != null) and (labels | index("proposal") != null) and allowed($who)
      then "correct" else "ignore" end
  elif $ev == "issues" and .action == "labeled"
       and (.label.name == "idea" or .label.name == "bug") and allowed(.sender.login)
  then "request"
  else "ignore" end
' "$json"
