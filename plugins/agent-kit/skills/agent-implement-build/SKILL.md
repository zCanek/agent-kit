---
name: agent-implement-build
description: Agent kit role, full lane part 2. Implement the Spec Kit tasks on the agent branch, converge, run the gates and open the PR. Run by the kit's `implement` job.
---

# Full lane, part 2: implement and open the PR

Continue on the current `agent/P-<n>` branch. Read `AGENTS.md`, `docs/agent/README.md` and the
feature's `spec.md`, `plan.md`, `tasks.md`.

1. Run `/speckit-implement` phase by phase, committing per phase. If `AGENTS.md` names files to
   read before UI changes, read them first.
2. Run `/speckit-converge` and implement any task it appends.
3. Gates: run every command in `$GATES`. After 3 consecutive failed attempts: write
   `docs/agent/state/P-<n>.md` with `status: blocked`, push, comment the last 40 lines of
   output on the issue, add `needs-approval` to it, and stop.
4. Write `docs/agent/state/P-<n>.md` with `status: done`, the feature directory and a one-line
   summary. Push.
5. Open a PR into `main` with `.github/PULL_REQUEST_TEMPLATE/agent.md`, body starting with
   `Fixes #<n>`.

Never merge, never push to `main`, never touch `.github/workflows/` (GitHub refuses the push), never touch the rest of `.github/`, deploy scripts or infrastructure unless the approved proposal says so, and never create or push `prod-*` tags.
