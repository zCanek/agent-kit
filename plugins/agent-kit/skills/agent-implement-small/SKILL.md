---
name: agent-implement-small
description: Agent kit role. Build an approved size-S proposal with TDD on its acceptance criteria and open the PR. Run by the kit's `implement` job.
---

# Build a small proposal (size S)

Read `AGENTS.md`, `docs/agent/README.md` and `docs/agent/project-map.md` (if present). Your
instructions name the issue `#<n>`, the id `P-<n>` and the file holding the approved proposal.

1. Create branch `agent/P-<n>` from `main` and push it right away.
2. First commit: `docs/proposals/P-<n>.md`, the approved proposal exactly as given, with
   front matter `id`, `title`, `size`, `issue: <n>`, `status: approved`.
3. The acceptance criteria are the spec. For each, write a failing test, watch it fail,
   implement the minimum to pass (TDD). Commit in small steps.
4. If it turns out larger than S or touches the closed list in `docs/agent/README.md`:
   write `docs/agent/state/P-<n>.md` with `status: blocked` and why, push, comment on the
   issue in Spanish, add the label `needs-approval` to it, and stop.
5. Gates: run every command in `$GATES`. After 3 consecutive failed attempts, block as in
   step 4 with the last 40 lines of output.
6. Write `docs/agent/state/P-<n>.md` with `status: done` and a one-line summary. Push.
7. Open a PR into `main` with `.github/PULL_REQUEST_TEMPLATE/agent.md`, body starting with
   `Fixes #<n>`, listing each criterion and how it was verified.

Never merge, never push to `main`, never touch `.github/workflows/` (GitHub refuses the push), never touch the rest of `.github/`, deploy scripts or infrastructure unless the approved proposal says so, and never create or push `prod-*` tags.
