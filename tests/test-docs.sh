#!/usr/bin/env bash
# The user docs must match the kit: every input, label, variable, secret and job is in
# docs/referencia.md with its real default, every relative link and anchor resolves, and the
# upgrade command in docs/actualizar.md changes both pins of the caller template.
cd "$(dirname "$0")/.." || exit 1
# shellcheck source=tests/lib.sh
source tests/lib.sh

out=$(python3 - <<'PY'
import json, pathlib, re, yaml
ref = pathlib.Path("docs/referencia.md").read_text()
rows = {}
for line in ref.splitlines():
    m = re.match(r"\| `([^`]+)` \| (.*) \|$", line)
    if m:
        rows.setdefault(m.group(1), []).append([c.strip() for c in m.group(2).split(" | ")])
wf = yaml.safe_load(pathlib.Path(".github/workflows/agent.yml").read_text())
call = wf.get("on", wf.get(True))["workflow_call"]
errs = []
for name, spec in call["inputs"].items():
    want = "obligatoria" if spec.get("required") else ("vacío" if spec.get("default", "") == "" else f"`{spec['default']}`")
    got = [r[0] for r in rows.get(name, [])]
    if name == "models":
        for k, v in json.loads(spec["default"]).items():
            if not any(r[-1] == f"`{v}`" for r in rows.get(k, [])):
                errs.append(f"model {k}: want {v}")
        want = got[0] if got else want
    if want not in got:
        errs.append(f"input {name}: want {want}, got {got}")
for name, job in wf["jobs"].items():
    t = job.get("timeout-minutes")
    if not any(r[-1] == (f"{t} min" if t else "ninguno propio") for r in rows.get(name, [])):
        errs.append(f"job {name}: timeout {t}")
tpl = "".join(p.read_text() for p in pathlib.Path("plugins/agent-kit/templates").glob("*.yml"))
names = set(call["secrets"]) | set(re.findall(r"\b(?:vars|secrets)\.([A-Z_]+)", tpl))
names |= {l["name"] for l in json.loads(pathlib.Path("plugins/agent-kit/templates/labels.json").read_text())}
errs += [f"{n} is not in referencia.md" for n in sorted(names) if n not in rows]

def anchors(p):
    heads = re.findall(r"^#+ (.+)$", p.read_text(), re.M)
    return {re.sub(r"[^\w\- ]", "", h.lower()).replace(" ", "-") for h in heads}
for p in [pathlib.Path("README.md"), *pathlib.Path("docs").glob("*.md")]:
    for target in re.findall(r"\]\((?!https?:)([^)]+)\)", p.read_text()):
        path, _, anchor = target.partition("#")
        dest = (p.parent / path) if path else p
        if not dest.exists():
            errs.append(f"{p}: broken link {target}")
        elif anchor and anchor not in anchors(dest):
            errs.append(f"{p}: no heading for {target}")
print("; ".join(errs))
PY
); check "docs match the workflow, the templates and each other" 0 $? "" "$out"

tmp=$(mktemp -d); trap 'rm -r "$tmp"' EXIT
old=$(printf 'a%.0s' {1..40}); new=$(printf 'b%.0s' {1..40})
sed "s/{{KIT_SHA}}/$old/g; s/{{KIT_TAG}}/v1.0.0/g" plugins/agent-kit/templates/agent.yml > "$tmp/agent.yml"
cmd=$(grep '^perl -pi' docs/actualizar.md)
(cd "$tmp" && mkdir -p .github/workflows && mv agent.yml .github/workflows/ && TAG=v9.9.9 SHA=$new bash -c "$cmd")
check "the documented upgrade command changes both pins" 0 0 "2 0" \
  "$(grep -c "$new # v9.9.9" "$tmp/.github/workflows/agent.yml") $(grep -c "$old" "$tmp/.github/workflows/agent.yml")"
finish
