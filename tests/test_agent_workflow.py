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
for p in re.findall(r"\.agent-kit/prompts/([\w-]+\.md)", text):
    check(f"prompt {p} exists", (ROOT / "prompts" / p).exists())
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
check("approve: merges an approved proposal PR", "gh pr merge" in ap and "--squash" in ap)
check("approve: labels an approved bug bug-approved", "--add-label bug-approved" in ap)
check("approve: acts only on decision approve", "decision == 'approve'" in ap)
pr = dump.get("propose", "")
check("propose: uses proposal-cap.sh", "proposal-cap.sh" in pr)
check("propose: single-flight", jobs.get("propose", {}).get("concurrency", {}).get("group") == "agent-proposal-writer")
check("propose: never answers bots", "sender.type" in pr)
check("digest: only on manual dispatch job=digest",
      "workflow_dispatch" in str(jobs.get("digest", {}).get("if", ""))
      and "digest" in str(jobs.get("digest", {}).get("if", "")))

if failures:
    sys.exit(f"{len(failures)} failed")
