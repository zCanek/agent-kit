#!/usr/bin/env python3
"""Static guards for the reusable workflow .github/workflows/agent.yml."""
import pathlib
import re
import sys

import yaml

ROOT = pathlib.Path(__file__).resolve().parents[1]
WF = ROOT / ".github/workflows/agent.yml"
failures = []


def check(name, cond):
    print(("ok   " if cond else "FAIL ") + name)
    if not cond:
        failures.append(name)


if not WF.exists():
    sys.exit(f"FAIL: missing {WF}")
text = WF.read_text()
wf = yaml.safe_load(text)
on = wf.get(True) or wf.get("on")
jobs = wf.get("jobs", {})
dump = {name: yaml.safe_dump(job, width=1000) for name, job in jobs.items()}
steps = {name: job.get("steps", []) for name, job in jobs.items()}


def uses(job, action):
    return [s for s in steps[job] if str(s.get("uses", "")).startswith(action)]


# ---- workflow-wide
check("only trigger is workflow_call", set(on) == {"workflow_call"})
check("default token is contents: read", wf.get("permissions") == {"contents": "read"})
call = on["workflow_call"]
for i in ("kit_sha", "approver", "gates"):
    check(f"input {i} is required", call["inputs"].get(i, {}).get("required") is True)
for i in ("contributors", "setup", "required_checks", "security_paths", "ui_paths", "models",
          "staging_url", "audit_tools", "audit_enabled", "security_review_enabled",
          "ui_review_enabled", "agent_bot"):
    check(f"input {i} declared", i in call["inputs"])
for s in ("CLAUDE_CODE_OAUTH_TOKEN", "AGENT_APP_ID", "AGENT_APP_PRIVATE_KEY"):
    check(f"secret {s} required", call["secrets"].get(s, {}).get("required") is True)
check("no per-token API key", "ANTHROPIC_API_KEY" not in text)
check("no production key", "PROD_SSH_KEY" not in text)
check("never waits with gh pr checks --watch", not re.search(r"gh pr checks[^\n]*--watch", text))
for name in jobs:
    kit = [s for s in uses(name, "actions/checkout")
           if s.get("with", {}).get("repository") == "zCanek/agent-kit"]
    check(f"{name}: checks out the kit at inputs.kit_sha into .agent-kit",
          len(kit) == 1 and kit[0]["with"].get("ref") == "${{ inputs.kit_sha }}"
          and kit[0]["with"].get("path") == ".agent-kit")
    check(f"{name}: excludes .agent-kit from git", ".agent-kit/" in dump[name] and "info/exclude" in dump[name])
    check(f"{name}: mints the agent app token", len(uses(name, "actions/create-github-app-token")) == 1)
skills_used = re.findall(r"\.agent-kit/(plugins/agent-kit/skills/[\w-]+/SKILL\.md)", text)
check("roles are skills of the plugin", len(set(skills_used)) == 10 and "prompts/" not in text)
for p in set(skills_used):
    check(f"skill {p} exists", (ROOT / p).exists())
for p in re.findall(r"\.agent-kit/scripts/([\w-]+\.sh)", text):
    check(f"script {p} exists", (ROOT / "scripts" / p).exists())

# ---- approve / propose / digest (Task 3)
for name in ("approve", "propose", "digest"):
    check(f"job {name} exists", name in jobs)
for name in ("approve", "propose"):
    check(f"{name}: decides with authorize.sh", "authorize.sh" in dump.get(name, ""))
    check(f"{name}: if does not compare the comment author directly",
          "comment.user.login" not in str(jobs.get(name, {}).get("if", "")))
ap = dump.get("approve", "")
check("approve: never merges", "gh pr merge" not in ap)
check("approve: labels the issue approved and drops proposal", "--add-label approved --remove-label proposal" in ap)
check("approve: refuses a proposal edited after the /aprobar",
      "proposal-comment.sh" in ap and "comment.created_at" in ap and "updated_at" in ap)
check("approve: only on issues", "!github.event.issue.pull_request" in str(jobs["approve"]["if"]))
check("approve and propose: Duet's app passed to authorize.sh",
      all("inputs.duet_app" in dump[n] for n in ("approve", "propose")))
check("input duet_app declared, no duet_bot or approval_apps", "duet_app" in call["inputs"] and "duet_bot" not in text and "approval_apps" not in call["inputs"])
check("approve: acts only on decision approve", "decision == 'approve'" in ap)
pr = dump.get("propose", "")
check("propose: no daily cap", "proposal-cap" not in text)
check("propose: one queue per issue, so a burst is not dropped",
      jobs.get("propose", {}).get("concurrency", {}).get("group") == "agent-propose-${{ github.event.issue.number }}")
check("propose: only issues, never PRs", "!github.event.issue.pull_request" in str(jobs["propose"]["if"]))
check("propose: never answers bots", "sender.type" in pr)
check("digest: only on manual dispatch job=digest",
      "workflow_dispatch" in str(jobs.get("digest", {}).get("if", ""))
      and "digest" in str(jobs.get("digest", {}).get("if", "")))

# ---- implement (Task 4)
im = jobs.get("implement", {})
imd = dump.get("implement", "")
check("job implement exists", "implement" in jobs)
check("implement: single-flight", im.get("concurrency", {}).get("group") == "agent-implementer"
      and im.get("concurrency", {}).get("cancel-in-progress") is False)
check("implement: picks work with next-work.sh in a shell step",
      any("next-work.sh" in str(s.get("run", "")) for s in steps.get("implement", [])))
claude = [s for s in steps.get("implement", []) if str(s.get("uses", "")).startswith("anthropics/claude-code-action")]
prompts = {re.search(r"skills/agent-([\w-]+)/SKILL\.md", s["with"]["prompt"]).group(1): s for s in claude}
LANES = {"implement-spec", "implement-build", "implement-small", "fix-bug"}
check("implement: four claude steps (spec, build, small, bug)", set(prompts) == LANES)
if set(prompts) == LANES:
    sp, bu, sm, bg = (prompts[k] for k in ("implement-spec", "implement-build", "implement-small", "fix-bug"))
    check("full lane: spec step only for lane full", "lane == 'full'" in sp["if"])
    check("full lane: spec model is spec or spec_l by size",
          "spec_l" in sp["with"]["claude_args"] and ".spec" in sp["with"]["claude_args"])
    check("full lane: build only if not blocked", "lane == 'full'" in bu["if"] and "ready" in bu["if"])
    check("small lane step", "lane == 'small'" in sm["if"])
    check("bug lane step", "lane == 'bug'" in bg["if"])
    for k, st in prompts.items():
        if k != "implement-spec":
            check(f"{k}: uses the build model", "fromJSON(inputs.models).build" in st["with"]["claude_args"])
        check(f"{k}: gets GATES", "GATES" in st.get("env", {}))
setup = [s for s in steps.get("implement", []) if "inputs.setup" in str(s.get("run", ""))]
check("implement: setup runs only when there is work", len(setup) == 1 and "steps.pick.outputs.lane" in str(setup[0].get("if", "")))
on_text = str(im.get("if", ""))
check("implement: no longer started by merging a proposal PR", "'proposal'" not in on_text)
for trig in ("'approved'", "schedule", "workflow_dispatch"):
    check(f"implement: triggered by {trig}", trig in on_text)

# ---- review (Task 5)
rv = jobs.get("review", {})
rvd = dump.get("review", "")
rvs = steps.get("review", [])
check("job review exists", "review" in jobs)
rif = str(rv.get("if", ""))
check("review: on agent/* and claude/* PRs only",
      "startsWith(github.event.pull_request.head.ref, 'agent/')" in rif
      and "startsWith(github.event.pull_request.head.ref, 'claude/')" in rif)
idx_rm = next((i for i, st in enumerate(rvs) if "rm -f review-verdict.json security-verdict.json" in str(st.get("run", ""))), None)
idx_cl = next((i for i, st in enumerate(rvs) if str(st.get("uses", "")).startswith("anthropics/claude-code-action")), None)
check("review: discards committed verdicts before any claude step",
      idx_rm is not None and idx_cl is not None and idx_rm < idx_cl)
rcl = [st for st in rvs if str(st.get("uses", "")).startswith("anthropics/claude-code-action")]
check("review: base and security reviewers", len(rcl) == 2
      and any("skills/agent-review/" in st["with"]["prompt"] for st in rcl)
      and any("skills/agent-review-security/" in st["with"]["prompt"] for st in rcl))
sec = next((st for st in rcl if "agent-review-security" in st["with"]["prompt"]), {})
check("review: security only when enabled and paths match",
      "inputs.security_review_enabled == 'true'" in str(sec.get("if", "")) and "steps.paths.outputs.security == 'true'" in str(sec.get("if", "")))
check("review: allowed_bots from inputs.agent_bot",
      all(st["with"].get("allowed_bots") == "${{ inputs.agent_bot }}" for st in rcl))
check("review: verdicts in RUNNER_TEMP", "RUNNER_TEMP" in rvd and "review-verdict.json" in rvd and "security-verdict.json" in rvd)
merge = next((st for st in rvs if "gh pr merge" in str(st.get("run", ""))), {})
mrun = str(merge.get("run", ""))
check("review: merge waits with wait-checks excluding its own workflow",
      "wait-checks.sh" in mrun and '--exclude-workflow "$WORKFLOW"' in mrun and "github.workflow" in str(merge.get("env", {})))
check("review: merge passes each required check", "--require" in mrun and "REQUIRED" in str(merge.get("env", {})))
check("review: merges only agent/* branches", "startsWith(github.event.pull_request.head.ref, 'agent/')" in str(merge.get("if", "")))
check("review: failure path labels needs-attention", "needs-attention" in mrun)
check("review: scripts used", "match-paths.sh" in rvd)

# ---- ui-review and audit (Task 7)
for name in ("ui-review", "audit"):
    check(f"job {name} exists", name in jobs)
    check(f"{name}: never merges", "gh pr merge" not in dump.get(name, ""))
ui = jobs.get("ui-review", {}); uid = dump.get("ui-review", ""); uis = steps.get("ui-review", [])
uif = str(ui.get("if", ""))
check("ui-review: after a successful deploy run", "workflow_run" in uif and "conclusion == 'success'" in uif)
check("ui-review: switch and staging url", "inputs.ui_review_enabled == 'true'" in uif and "inputs.staging_url != ''" in uif)
check("ui-review: ui_paths over the merged commit", "match-paths.sh" in uid and "UI_PATHS" in uid and "~1" in uid)
pw = next((i for i, st in enumerate(uis) if "playwright" in str(st.get("run", "")) and "install" in str(st.get("run", ""))), None)
su = next((i for i, st in enumerate(uis) if "inputs.setup" in str(st.get("run", ""))), None)
check("ui-review: installs Playwright chromium after setup", pw is not None and su is not None and su < pw)
ucl = [st for st in uis if str(st.get("uses", "")).startswith("anthropics/claude-code-action")]
check("ui-review: reviewer-ui with the review model", len(ucl) == 1 and "agent-review-ui" in ucl[0]["with"]["prompt"]
      and "fromJSON(inputs.models).review" in ucl[0]["with"]["claude_args"])
check("ui-review: staging env", len(ucl) == 1 and {"STAGING_URL", "STAGING_BASIC_AUTH"} <= set(ucl[0].get("env", {})))
au = jobs.get("audit", {}); aud = dump.get("audit", ""); aus = steps.get("audit", [])
auf = str(au.get("if", ""))
check("audit: weekly schedule or dispatch, behind the switch",
      "inputs.audit_enabled == 'true'" in auf and "github.event.schedule == inputs.audit_cron" in auf and "'audit'" in auf)
check("audit: runs audit_tools into RUNNER_TEMP/audit", "AUDIT_TOOLS" in aud and "RUNNER_TEMP/audit" in aud and "tail -n 200" in aud)
check("audit: reads the radar", "raw.githubusercontent.com/zCanek/radar/main/" in aud)
check("audit: no proposal cap script", "proposal-cap.sh" not in aud)
acl = [st for st in aus if str(st.get("uses", "")).startswith("anthropics/claude-code-action")]
check("audit: auditor with the spec model", len(acl) == 1 and "agent-audit" in acl[0]["with"]["prompt"]
      and "fromJSON(inputs.models).spec" in acl[0]["with"]["claude_args"])
check("audit: its own single-flight group (review I5)", au.get("concurrency", {}).get("group") == "agent-audit")

# ---- digest usage report (Task 8 fix: the app token has no Actions permission)
dg = jobs.get("digest", {})
usage = [st for st in steps.get("digest", []) if "usage-report.sh" in str(st.get("run", ""))]
check("digest: usage report in a shell step with github.token",
      len(usage) == 1 and usage[0].get("env", {}).get("GH_TOKEN") == "${{ github.token }}")
check("digest: job may read Actions runs", dg.get("permissions", {}).get("actions") == "read")

# ---- final review fixes
allc = [(n, st) for n in jobs for st in steps[n] if str(st.get("uses", "")).startswith("anthropics/claude-code-action")]
for n, st in allc:
    w = st.get("with", {})
    check(f"{n}/{st.get('name', '?')}: allowed_bots is the agent bot", w.get("allowed_bots") == "${{ inputs.agent_bot }}")
    check(f"{n}/{st.get('name', '?')}: explicit tool policy and RUNNER_TEMP (I8)",
          "--allowedTools" in w.get("claude_args", "") and "--add-dir ${{ runner.temp }}" in w.get("claude_args", ""))
imif = str(jobs["implement"].get("if", ""))
check("implement: the approved label counts only from the agent bot",
      "github.event.label.name == 'approved' && github.event.sender.login == inputs.agent_bot" in imif)
pick = next(st for st in steps["implement"] if st.get("id") == "pick")
check("implement: next-work gets AGENT_BOT (C1)", pick.get("env", {}).get("AGENT_BOT") == "${{ inputs.agent_bot }}")
check("implement: a merged agent/* PR starts the next item (I6)", "startsWith(github.event.pull_request.head.ref, 'agent/')" in imif)
lab = [st for st in steps["implement"] if "--add-label agent-implementation" in str(st.get("run", ""))]
check("implement: labels its PR agent-implementation deterministically (I4)", len(lab) == 1 and "always()" in str(lab[0].get("if", "")))
fl = [st for st in steps["implement"] if "failure()" in str(st.get("if", "")) and "needs-attention" in str(st.get("run", ""))]
check("implement: a crash comments on its issue with needs-attention", len(fl) == 1 and "gh issue comment" in fl[0]["run"])
check("implement: gives the approved proposal to Claude", "proposal-comment.sh" in str(pick.get("run", "")) and "proposal.md" in str(pick.get("run", "")))
mg = next(st for st in steps["review"] if "gh pr merge" in str(st.get("run", "")))
mif = str(mg.get("if", ""))
check("review: merges only PRs the agent bot opened from this repo (I2)",
      "github.event.pull_request.user.login == inputs.agent_bot" in mif and "github.event.pull_request.head.repo.full_name == github.repository" in mif)
check("review: merge step runs even if a review step failed (I6)", "!cancelled()" in mif)

# ---- v1.0.2: every job that runs Claude reports its failure with the run link
for name in ("propose", "review", "ui-review", "audit"):
    rep = [st for st in steps[name] if "failure()" in str(st.get("if", ""))]
    check(f"{name}: reports a failure with the run link and needs-attention",
          len(rep) == 1 and "RUN_URL" in rep[0].get("env", {}) and "github.run_id" in rep[0]["env"]["RUN_URL"]
          and "needs-attention" in rep[0]["run"] and rep is not None and steps[name][-1] is rep[0])
# ---- v1.0.3: cleaned token and the failure reason
for n, st in allc:
    check(f"{n}/{st.get('name', '?')}: uses the cleaned token", st["with"].get("claude_code_oauth_token") == "${{ env.CLAUDE_TOKEN }}")
for name in {n for n, _ in allc}:
    idx_c = next((i for i, st in enumerate(steps[name]) if "clean-token.sh" in str(st.get("run", ""))), None)
    idx_f = next(i for i, st in enumerate(steps[name]) if str(st.get("uses", "")).startswith("anthropics/claude-code-action"))
    check(f"{name}: cleans the token before Claude", idx_c is not None and idx_c < idx_f)
for name in ("propose", "review", "ui-review", "audit", "implement"):
    rep = [st for st in steps[name] if "failure()" in str(st.get("if", ""))]
    check(f"{name}: failure report says why", len(rep) == 1 and "claude-error.sh" in rep[0]["run"] and "$why" in rep[0]["run"])

# ---- v2.1.1: wait-checks reads check runs with the Actions token (the app has no Checks permission)
rvp = jobs["review"].get("permissions", {})
check("review: job may read checks, statuses and PRs",
      rvp.get("checks") == "read" and rvp.get("statuses") == "read" and rvp.get("pull-requests") == "read"
      and rvp.get("actions") == "read")
check("review: wait-checks runs with github.token",
      'GH_TOKEN="$CHECKS_TOKEN" bash .agent-kit/scripts/wait-checks.sh' in mrun and merge.get("env", {}).get("CHECKS_TOKEN") == "${{ github.token }}")
# ---- v2.1.3: the implementer works on main; a merged agent PR must not make it "untrusted"
for st in claude:
    check(f"implement/{st.get('name')}: restrict_untrusted_prs off", st["with"].get("restrict_untrusted_prs") == "false")
check("only the implementer turns restrict_untrusted_prs off",
      all("restrict_untrusted_prs" not in dump[n] for n in jobs if n != "implement"))
chk = [st for st in steps["implement"] if "branches/agent/$ID" in str(st.get("run", ""))]
check("implement: no branch after Claude is a failure", len(chk) == 1 and "exit 1" in chk[0]["run"]
      and "git ls-remote" not in chk[0]["run"] and chk[0].get("env", {}).get("GH_TOKEN") == "${{ steps.app.outputs.token }}")
# ---- v2.1.4: a plain YAML scalar ends at " #": every Claude prompt must reach the action whole
for job_name, job in jobs.items():
    for st in job.get("steps", []):
        pr = str(st.get("with", {}).get("prompt", ""))
        if "SKILL.md" in pr and ("Issue" in pr or "proposal" in pr):
            check(f"{job_name}/{st.get('name')}: prompt keeps the issue number and proposal path",
                  "${{ steps.pick.outputs.n }}" in pr and "proposal.md" in pr)
raw = open(WF).read()
check("no plain-scalar prompt contains ' #'",
      not re.search(r"^\s+prompt: (?!>|\|).* #", raw, re.M))
# ---- v2.1.7: proposals mention the approver so GitHub notifies them at once
for job_name in ("propose", "audit"):
    prs = [str(st.get("with", {}).get("prompt", "")) for st in steps[job_name] if "SKILL.md" in str(st.get("with", {}).get("prompt", ""))]
    check(f"{job_name}: prompt names the approver", any("${{ inputs.approver }}" in pr for pr in prs))
skill = (ROOT / "plugins/agent-kit/skills/agent-propose/SKILL.md").read_text()
check("proposal format mentions the approver", "@<approver>: para aprobar" in skill)
# ---- v2.2.0: code-review in the base review, pinned Impeccable in the UI review, Spec Kit guard
imp = [st for st in steps["ui-review"] if st.get("with", {}).get("repository") == "pbakaus/impeccable"]
check("ui-review: Impeccable comes from a pinned commit",
      len(imp) == 1 and re.fullmatch(r"[0-9a-f]{40}", str(imp[0]["with"].get("ref"))) is not None)
check("no Claude step installs plugins from a branch",
      not any(k in st.get("with", {}) for j in steps for st in steps[j] for k in ("plugins", "plugin_marketplaces")))
ui_skill = (ROOT / "plugins/agent-kit/skills/agent-review-ui/SKILL.md").read_text()
check("ui-review: the skill uses the checkout path", len(imp) == 1 and imp[0]["with"]["path"] + "/.claude/skills/impeccable/" in ui_skill)
pw = [str(st.get("run", "")) for st in steps["ui-review"] if "playwright" in str(st.get("run", ""))]
check("ui-review: Playwright is pinned", len(pw) == 1 and re.search(r"playwright@\d+\.\d+\.\d+", pw[0]) is not None)
names = [st.get("id") or st.get("name") for st in steps["implement"]]
check("implement: Spec Kit guard runs before the full lane",
      "speckit" in names and names.index("speckit") < names.index("Specify, plan, tasks, analyze (full lane)"))
if failures:
    sys.exit(f"{len(failures)} failed")
