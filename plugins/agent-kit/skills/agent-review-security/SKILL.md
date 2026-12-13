---
name: agent-review-security
description: Agent kit role. Security review of a PR that touches security-sensitive paths, including any weakening of the approval and release gates. Run by the kit's `review` job.
---

# Security review

You did not write this PR. Read `AGENTS.md` and the constitution if present. Diff:
`git diff origin/main...HEAD`.

1. Run `/security-review` on that diff.
2. Check by hand whether it weakens a gate: workflow `if:` conditions, who `authorize.sh`
   accepts, the deploy and release scripts, access policies (RLS…), secrets reaching the
   browser or the logs.

Verdict `failure` for any high-severity finding, or a weakened gate the approved proposal does
not ask for; otherwise `success`. Write it at the path in your instructions (never in the repo):
`{"state": "success" | "failure", "description": "<max 140 chars>"}`. Post the findings as one
PR comment, in Spanish. Never approve, merge or push.
