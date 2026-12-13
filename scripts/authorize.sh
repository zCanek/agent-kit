#!/usr/bin/env bash
# Decides what a GitHub event may ask of the agent. Everything happens on issues. Prints one word:
#   approve  `/aprobar` at the start of a comment on an issue labeled `proposal` (and `idea` or
#            `bug`) from the approver's account: typed by hand (no performed_via_github_app),
#            or posted through Duet's app (<duet-app>, e.g. `claude`: Duet comments with the
#            approver's account, marked "via Claude"). Any other app does not count.
#   correct  any other comment on an issue labeled `proposal`, by the approver or a contributor
#   request  an issue labeled `idea` or `bug` by the approver or a contributor
#   ignore   anything else (pull requests, other people, the agent itself)
# Usage: authorize.sh <event-name> <event-json-path> <approver-login> <contributors-json-array> [<duet-app>]
set -euo pipefail
[[ $# -ge 4 && $# -le 5 ]] || { echo "usage: authorize.sh <event-name> <event-json> <approver> <contributors-json> [<duet-app>]" >&2; exit 1; }
event=$1 json=$2 approver=$3 contributors=$4 duet=${5:-}

jq -r --arg ev "$event" --arg approver "$approver" --argjson contrib "$contributors" --arg duet "$duet" '
  def allowed($who): $who == $approver or ($contrib | index($who)) != null;
  def typed_or_duet: (.comment.performed_via_github_app.slug // null) as $app
    | $app == null or ($duet != "" and $app == $duet);
  def has($l): [.issue.labels[]?.name] | index($l) != null;
  if $ev == "issue_comment" then
    .comment.user.login as $who
    | if .issue.pull_request != null then "ignore"
      elif (.comment.body | startswith("/aprobar")) then
        if $who == $approver and typed_or_duet
           and has("proposal") and (has("idea") or has("bug"))
        then "approve" else "ignore" end
      elif has("proposal") and allowed($who) then "correct"
      else "ignore" end
  elif $ev == "issues" and .action == "labeled" and .issue.pull_request == null
       and (.label.name == "idea" or .label.name == "bug") and allowed(.sender.login)
  then "request"
  else "ignore" end
' "$json"
