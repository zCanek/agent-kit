#!/usr/bin/env bash
# Tests for scripts/authorize.sh: who may approve, correct or request agent work (all on issues).
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; SCRIPT="$HERE/../scripts/authorize.sh"
# shellcheck source=tests/lib.sh
source "$HERE/lib.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
APPROVER=the-approver; CONTRIB='["a-contributor"]'; DUET='claude'

# comment <file> <author> <body> <labels-json> [<app-slug>] [pr]
comment() {
  jq -n --arg a "$2" --arg b "$3" --argjson l "$4" --arg app "${5:-}" --arg pr "${6:-}" '{
    comment: {body: $b, user: {login: $a}, performed_via_github_app: (if $app == "" then null else {slug: $app} end)},
    issue: ({number: 7, labels: ($l | map({name: .}))} + (if $pr == "" then {} else {pull_request: {url: "x"}} end)),
    sender: {login: $a}}' > "$1"
}
labeled() { # file sender label
  jq -n --arg s "$2" --arg l "$3" '{action: "labeled", label: {name: $l}, issue: {number: 8, labels: [{name: $l}]}, sender: {login: $s}}' > "$1"
}
run() { bash "$SCRIPT" "$1" "$2" "$APPROVER" "$CONTRIB" "$DUET"; }
t() { # name expected file [event]
  local out; out=$(run "${4:-issue_comment}" "$3"); check "$1" 0 $? "$2" "$out"
}

comment "$T/a" the-approver "/aprobar" '["idea","proposal"]';            t "approver /aprobar on an idea with a proposal -> approve" approve "$T/a"
comment "$T/b" the-approver "/aprobar" '["bug","proposal"]';             t "approver /aprobar on a bug with a diagnosis -> approve" approve "$T/b"
comment "$T/c" the-approver "/aprobar" '["idea","proposal"]' claude;   t "approver's /aprobar via Duet (app claude) -> approve" approve "$T/c"
comment "$T/c2" 'claude[bot]' "/aprobar" '["idea","proposal"]' claude;  t "the Claude app's own bot /aprobar -> ignore" ignore "$T/c2"
comment "$T/c3" a-contributor "/aprobar" '["idea","proposal"]' claude;  t "contributor /aprobar via Duet's app -> ignore" ignore "$T/c3"
comment "$T/d" the-approver "/aprobar" '["idea","proposal"]' other-app;  t "approver /aprobar through another app -> ignore" ignore "$T/d"
comment "$T/e" a-contributor "/aprobar" '["idea","proposal"]';           t "contributor /aprobar -> ignore" ignore "$T/e"
comment "$T/f" 'acme-agent[bot]' "/aprobar" '["idea","proposal"]' acme;  t "the agent's own /aprobar -> ignore" ignore "$T/f"
comment "$T/g" the-approver "/aprobar" '["idea"]';                       t "/aprobar before there is a proposal -> ignore" ignore "$T/g"
comment "$T/h" the-approver "/aprobar" '["proposal"]';                   t "/aprobar on an issue that is neither idea nor bug -> ignore" ignore "$T/h"
comment "$T/i" the-approver "/aprobar" '["idea","proposal"]' "" pr;      t "/aprobar on a pull request -> ignore" ignore "$T/i"
comment "$T/j" the-approver "  /aprobar" '["idea","proposal"]';          t "/aprobar not at the start -> correct" correct "$T/j"
comment "$T/k" a-contributor "más corto" '["idea","proposal"]';          t "contributor comment on a proposal -> correct" correct "$T/k"
comment "$T/l" the-approver "más corto" '["idea","proposal"]' claude;  t "approver's correction via Duet -> correct" correct "$T/l"
comment "$T/m" stranger "más corto" '["idea","proposal"]';               t "stranger comment -> ignore" ignore "$T/m"
comment "$T/n" the-approver "gracias" '["idea","approved"]';             t "comment after approval -> ignore" ignore "$T/n"

labeled "$T/o" a-contributor idea;   t "contributor labels idea -> request" request "$T/o" issues
labeled "$T/p" the-approver bug;     t "approver labels bug -> request" request "$T/p" issues
labeled "$T/q" 'claude[bot]' idea;   t "the Claude app's bot labels idea -> ignore" ignore "$T/q" issues
labeled "$T/r" stranger bug;         t "stranger labels bug -> ignore" ignore "$T/r" issues
labeled "$T/s" the-approver approved; t "other label -> ignore" ignore "$T/s" issues

out=$(bash "$SCRIPT" issue_comment "$T/c" "$APPROVER" "$CONTRIB"); check "no Duet app configured: /aprobar via Duet -> ignore" 0 $? ignore "$out"
out=$(bash "$SCRIPT" issue_comment "$T/a" "$APPROVER" '[]' ''); check "empty Duet app: typed /aprobar still approves" 0 $? approve "$out"
out=$(run pull_request "$T/a"); check "other event -> ignore" 0 $? ignore "$out"
finish
