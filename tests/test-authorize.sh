#!/usr/bin/env bash
# Tests for scripts/authorize.sh: who may approve, correct or request agent work.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; SCRIPT="$HERE/../scripts/authorize.sh"
# shellcheck source=tests/lib.sh
source "$HERE/lib.sh"
T=$(mktemp -d)
APPROVER=the-approver; CONTRIB='["a-contributor"]'

# comment <file> <author> <body> <labels-json> <is-pr:true|false> [<app-slug>]
comment() {
  jq -n --arg a "$2" --arg b "$3" --argjson l "$4" --argjson pr "$5" --arg app "${6:-}" '{
    comment: {body: $b, user: {login: $a}, performed_via_github_app: (if $app == "" then null else {slug: $app} end)},
    issue: ({number: 7, labels: ($l | map({name: .}))} + (if $pr then {pull_request: {url: "x"}} else {} end)),
    sender: {login: $a, type: "User"}}' > "$1"
}
# labeled <file> <sender> <label>
labeled() {
  jq -n --arg s "$2" --arg l "$3" '{action: "labeled", label: {name: $l}, issue: {number: 8, labels: [{name: $l}]}, sender: {login: $s, type: "User"}}' > "$1"
}
run() { bash "$SCRIPT" "$1" "$2" "$APPROVER" "$CONTRIB"; }

comment "$T/1" the-approver "/aprobar" '["proposal"]' true
out=$(run issue_comment "$T/1"); check "approver /aprobar on proposal PR -> approve" 0 $? approve "$out"
comment "$T/2" the-approver "/aprobar" '["bug"]' false
out=$(run issue_comment "$T/2"); check "approver /aprobar on bug issue -> approve" 0 $? approve "$out"
comment "$T/3" the-approver "/aprobar" '["proposal"]' true claude
out=$(run issue_comment "$T/3"); check "approver /aprobar via an app -> ignore" 0 $? ignore "$out"
comment "$T/4" a-contributor "/aprobar" '["proposal"]' true
out=$(run issue_comment "$T/4"); check "contributor /aprobar -> ignore" 0 $? ignore "$out"
comment "$T/5" stranger "looks good" '["proposal"]' true
out=$(run issue_comment "$T/5"); check "stranger comment -> ignore" 0 $? ignore "$out"
comment "$T/6" a-contributor "change the scope" '["proposal"]' true
out=$(run issue_comment "$T/6"); check "contributor comment on proposal PR -> correct" 0 $? correct "$out"
comment "$T/7" the-approver "change the scope" '["proposal"]' true
out=$(run issue_comment "$T/7"); check "approver comment on proposal PR -> correct" 0 $? correct "$out"
comment "$T/8" the-approver "/aprobar" '[]' true
out=$(run issue_comment "$T/8"); check "/aprobar on a PR without proposal label -> ignore" 0 $? ignore "$out"
comment "$T/9" a-contributor "change it" '["bug"]' false
out=$(run issue_comment "$T/9"); check "comment on a bug issue -> ignore" 0 $? ignore "$out"
comment "$T/10" the-approver "  /aprobar" '["proposal"]' true
out=$(run issue_comment "$T/10"); check "/aprobar not at the start -> correct, not approve" 0 $? correct "$out"

labeled "$T/11" a-contributor idea
out=$(run issues "$T/11"); check "contributor labels idea -> request" 0 $? request "$out"
labeled "$T/12" the-approver bug
out=$(run issues "$T/12"); check "approver labels bug -> request" 0 $? request "$out"
labeled "$T/13" stranger bug
out=$(run issues "$T/13"); check "stranger labels bug -> ignore" 0 $? ignore "$out"
labeled "$T/14" a-contributor bug-approved
out=$(run issues "$T/14"); check "other label -> ignore" 0 $? ignore "$out"

out=$(run pull_request "$T/1"); check "other event -> ignore" 0 $? ignore "$out"
out=$(bash "$SCRIPT" issue_comment "$T/6" "$APPROVER" '[]'); check "empty contributors: contributor comment -> ignore" 0 $? ignore "$out"
comment "$T/15" the-approver "/aprobar" '["bug"]' true
out=$(run issue_comment "$T/15"); check "/aprobar on a PR labeled bug -> ignore" 0 $? ignore "$out"
comment "$T/16" the-approver "/aprobar" '["proposal"]' false
out=$(run issue_comment "$T/16"); check "/aprobar on an issue labeled proposal -> ignore" 0 $? ignore "$out"
comment "$T/17" the-approver "/aprobar" '["proposal"]' true claude
out=$(bash "$SCRIPT" issue_comment "$T/17" "$APPROVER" "$CONTRIB" '["claude"]' acme-agent[bot]); check "approver /aprobar via an allowed app -> approve" 0 $? approve "$out"
comment "$T/18" the-approver "/aprobar" '["proposal"]' true other-app
out=$(bash "$SCRIPT" issue_comment "$T/18" "$APPROVER" "$CONTRIB" '["claude"]' acme-agent[bot]); check "approver /aprobar via a different app -> ignore" 0 $? ignore "$out"
comment "$T/19" the-approver "/aprobar" '["proposal"]' true acme-agent
out=$(bash "$SCRIPT" issue_comment "$T/19" "$APPROVER" "$CONTRIB" '["acme-agent"]' acme-agent[bot]); check "the agent's own app never approves, even if listed" 0 $? ignore "$out"
comment "$T/20" a-contributor "/aprobar" '["proposal"]' true claude
out=$(bash "$SCRIPT" issue_comment "$T/20" "$APPROVER" "$CONTRIB" '["claude"]' acme-agent[bot]); check "allowed app for a non-approver -> ignore" 0 $? ignore "$out"
out=$(bash "$SCRIPT" issue_comment "$T/1" "$APPROVER" "$CONTRIB" '' ''); check "empty approval apps: typed /aprobar still approves" 0 $? approve "$out"
finish
