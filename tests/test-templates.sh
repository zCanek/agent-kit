#!/usr/bin/env bash
# shellcheck disable=SC2016  # fake programs and embedded python are single-quoted on purpose
# Tests for plugins/agent-kit/templates and the instalar skill.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$HERE/.."
# shellcheck source=tests/lib.sh
source "$HERE/lib.sh"
TPL="$ROOT/plugins/agent-kit/templates"; SKILL="$ROOT/plugins/agent-kit/skills/instalar/SKILL.md"

py() { python3 -I -c "$1" "${@:2}" 2>&1; }
for f in "$TPL"/*.yml; do
  [[ -e "$f" ]] || { check "templates exist" 0 1; break; }
  out=$(py 'import re,sys,yaml; yaml.safe_load(re.sub(r"\{\{[A-Z_]+\}\}", "x", open(sys.argv[1]).read())); print("ok")' "$f")
  check "$(basename "$f") parses as YAML" 0 0 ok "$out"
done
out=$(py 'import json,sys; print(" ".join(sorted(l["name"] for l in json.load(open(sys.argv[1])))))' "$TPL/labels.json")
check "labels.json has exactly the 8 labels" 0 0 "agent-implementation approved bug digest idea needs-approval needs-attention proposal" "$out"
out=$(py 'import json,sys; ls=json.load(open(sys.argv[1])); print(all(set(l)=={"name","color","description"} and len(l["color"])==6 for l in ls))' "$TPL/labels.json")
check "every label has a 6-hex color and a description" 0 0 True "$out"

missing=""
while IFS= read -r p; do grep -qF "$p" "$SKILL" 2>/dev/null || missing+=" $p"; done < <(cat "$TPL"/* | grep -o '{{[A-Z_]*}}' | sort -u)
check "every template placeholder is explained in SKILL.md" 0 0 "" "$missing"
out=$(sed -n '2,/^---$/p' "$SKILL" | grep -cE '^(name: instalar|description: .{40,})$')
check "SKILL.md front matter: name instalar and a description" 0 0 2 "$out"

# The caller template must call the kit correctly.
out=$(py '
import re,sys,yaml
src=open(sys.argv[1]).read(); kit=yaml.safe_load(open(sys.argv[2]))
on=kit.get(True) or kit["on"]; inputs=on["workflow_call"]["inputs"]; secrets=on["workflow_call"]["secrets"]
job=yaml.safe_load(re.sub(r"\{\{[A-Z_]+\}\}", "x", src))["jobs"]["agent"]
errs=[]
if "zCanek/agent-kit/.github/workflows/agent.yml@{{KIT_SHA}} # {{KIT_TAG}}" not in src: errs.append("uses not pinned")
if "kit_sha: {{KIT_SHA}}" not in src: errs.append("kit_sha differs from uses")
if job.get("if") != "vars.AGENT_ENABLED == '"'"'true'"'"'": errs.append("no AGENT_ENABLED switch")
w=job.get("with",{})
if w.get("approver") != "${{ vars.APPROVER_LOGIN }}": errs.append("approver not from vars")
errs += [f"unknown input {k}" for k in w if k not in inputs]
perms=yaml.safe_load(re.sub(r"\{\{[A-Z_]+\}\}", "x", src)).get("permissions",{})
errs += [f"caller lacks {k}: read" for k in ("checks","statuses","pull-requests") if perms.get(k) != "read"]
errs += [f"missing required input {k}" for k,v in inputs.items() if v.get("required") and k not in w]
errs += [f"missing secret {k}" for k,v in secrets.items() if v.get("required") and k not in job.get("secrets",{})]
for v in ("AUDIT_ENABLED","SECURITY_REVIEW_ENABLED","UI_REVIEW_ENABLED"):
    if f"vars.{v}" not in src: errs.append(f"{v} not passed")
print("; ".join(errs) or "ok")' "$TPL/agent.yml" "$ROOT/.github/workflows/agent.yml")
check "caller template matches the kit workflow" 0 0 ok "$out"

out=$(py '
import sys,yaml
r=yaml.safe_load(open(sys.argv[1])); on=r.get(True) or r["on"]; s=open(sys.argv[1]).read()
errs=[]
if on != {"push":{"tags":["prod-*"]}}: errs.append(f"trigger {on}")
if "github.ref_name" not in s or "PROD_OK" not in s: errs.append("no tag passed or no PROD_OK check")
if "vars.DEPLOY_ENABLED" not in s: errs.append("no DEPLOY_ENABLED switch")
print("; ".join(errs) or "ok")' "$TPL/release.yml")
check "release template: tag push, passes the tag, checks PROD_OK" 0 0 ok "$out"

out=$(py 'import sys,yaml; d=yaml.safe_load(open(sys.argv[1])); on=d.get(True) or d["on"]; print("paths" in str(on))' "$TPL/kit-sha.yml")
check "kit-sha: runs on every PR (it is a required check)" 0 0 False "$out"
# kit-sha.yml: run its check against fixture callers.
KS=$(mktemp -d); trap 'rm -rf "$KS"' EXIT
py 'import sys,yaml; print(yaml.safe_load(open(sys.argv[1]))["jobs"]["kit-sha"]["steps"][1]["run"])' "$TPL/kit-sha.yml" > "$KS/check.sh"
A=0123456789abcdef0123456789abcdef01234567; B=89abcdef0123456789abcdef0123456789abcdef
ks() { rm -rf "$KS/r"; mkdir -p "$KS/r/.github/workflows"; printf '%b' "$1" > "$KS/r/.github/workflows/agent.yml"
  [[ -n "${2:-}" ]] && printf '%b' "$2" > "$KS/r/.github/workflows/ci.yml"
  (cd "$KS/r" && bash "$KS/check.sh" >/dev/null 2>&1); echo $?; }
caller() { printf '    uses: zCanek/agent-kit/.github/workflows/agent.yml@%s # v1\\n    with:\\n      kit_sha: %s # v1\\n' "$1" "$2"; }
check "kit-sha: equal SHAs pass" 0 0 0 "$(ks "$(caller $A $A)" 'name: ci\n')"
check "kit-sha: different SHAs fail" 0 0 1 "$(ks "$(caller $A $B)")"
check "kit-sha: a tag instead of a SHA fails" 0 0 1 "$(ks "$(caller v1.0.2 v1.0.2)")"
check "kit-sha: missing kit_sha fails" 0 0 1 "$(ks '    uses: zCanek/agent-kit/.github/workflows/agent.yml@'$A'\n')"
check "kit-sha: no caller at all fails" 0 0 1 "$(ks 'name: x\n')"
check "kit-sha: a second, mismatched caller fails" 0 0 1 "$(ks "$(caller $A $A)" "$(caller $B $A)")"
out=$(grep -c '^name: agent-' "$ROOT"/plugins/agent-kit/skills/agent-*/SKILL.md | grep -c ':1$')
check "10 role skills, each with its name" 0 0 10 "$out"
missing=""
for f in "$ROOT"/plugins/agent-kit/skills/agent-*/SKILL.md; do
  n=$(sed -n 's/^name: //p' "$f"); [[ "$n" == "$(basename "$(dirname "$f")")" ]] || missing+=" $f"
  sed -n '2,/^---$/p' "$f" | grep -qE '^description: .{40,}' || missing+=" $f(description)"
done
check "every role skill: name matches its folder, has a description" 0 0 "" "$missing"
for sk in agent-audit agent-propose; do
  if grep -q '.github/workflows/' "plugins/agent-kit/skills/$sk/SKILL.md"; then r=0; else r=1; fi
  check "$sk knows the agent cannot push .github/workflows/" 0 "$r"
done
finish
