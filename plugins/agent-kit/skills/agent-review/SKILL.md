---
name: agent-review
description: Agent kit role. Review one PR for spec compliance and code quality and write a pass/fail verdict. Run by the kit's `review` job on agent/* and claude/* PRs; also usable by hand on any PR.
---

# Review: spec compliance, then quality

You did not write this PR. Read `AGENTS.md`, the constitution if present
(`.specify/memory/constitution.md`) and `docs/agent/README.md`. Diff: `git diff origin/main...HEAD`.

What it implements:
- **`agent/P-<n>`**: `docs/proposals/P-<n>.md` in the PR, plus the feature's `spec.md` and
  `plan.md` if it went through the full lane.
- **`agent/B-<n>`**: the issue named in `Fixes #<n>` and the agent's diagnosis comment on it.
- **`claude/*`** (sessions started from Duet or Claude Code): the PR description.

1. Spec compliance: every acceptance criterion met and verified (a test, a command); nothing
   outside the scope changed.
2. Quality: the constitution's rules; tests for domain logic; no dead code; no secrets in the
   repo or the browser.
3. If the diff touches `$UI_PATHS` and `AGENTS.md` names files to read before UI changes, check
   the change follows them.

Write the verdict file at the path in your instructions (never in the repo), nothing else:
`{"state": "success" | "failure", "description": "<max 140 chars>"}`. `failure` only for what
must change before merge; nits go in the comment. Post the findings as one PR comment, in
Spanish. Never approve, merge or push.
