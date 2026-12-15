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

**First action, before you read the diff:** call the Skill tool with skill `code-review` and args
`medium origin/main...HEAD`. Do it on every PR, however small: it is a separate search for bugs,
and reading the diff yourself does not replace it. Never pass `--fix` or `--comment`. Only if the
Skill tool returns an error, look for bugs by hand and say so in the comment.

Then check:

1. Spec compliance: every acceptance criterion met and verified (a test, a command); nothing
   outside the scope changed.
2. Bugs: check each `code-review` finding against the code. Keep the ones you can explain with a
   concrete input and its wrong result. Drop the rest, and anything that was already wrong before
   this PR.
3. Quality: the constitution's rules; tests for domain logic; no dead code; no secrets in the
   repo or the browser.
4. If the diff touches `$UI_PATHS` and `AGENTS.md` names files to read before UI changes, check
   the change follows them.

Write the verdict file at the path in your instructions (never in the repo), nothing else:
`{"state": "success" | "failure", "description": "<max 140 chars>"}`. `failure` only for what
must change before merge: an unmet criterion, a confirmed bug this PR adds, a leaked secret or a
broken rule of the constitution. Nits and refactors go in the comment. Post the findings as one PR comment, in
Spanish. Never approve, merge or push.
