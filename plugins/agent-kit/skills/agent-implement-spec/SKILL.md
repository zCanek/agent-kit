---
name: agent-implement-spec
description: Agent kit role, full lane part 1. Turn an approved M/L proposal into a Spec Kit spec, plan and tasks, with an analyze and size gate. Run by the kit's `implement` job.
---

# Full lane, part 1: specify, plan, tasks, analyze

Read `AGENTS.md`, `docs/agent/README.md` and `docs/agent/project-map.md` (if present). Your
instructions name the issue `#<n>`, the id `P-<n>`, its size and the file holding the approved
proposal.

1. Create branch `agent/P-<n>` from `main` and push it right away (it marks the work in progress).
2. First commit: `docs/proposals/P-<n>.md`, the approved proposal exactly as given, with front
   matter `id`, `title`, `size`, `issue: <n>`, `status: approved`.
3. Point `.specify/feature.json` at a new feature (next number) and run `/speckit-specify`
   (from the proposal's problem, scope and criteria), `/speckit-plan`, `/speckit-tasks`,
   committing after each. Never tick checklist items.
4. Run `/speckit-analyze`. Fix CRITICAL issues once and rerun; if any remains, block (step 6).
5. Size gate: if the plan is more than 2x the proposal's size or touches the closed list in
   `docs/agent/README.md`, block explaining what grew.
6. To block: write `docs/agent/state/P-<n>.md` with `status: blocked` and the reason, push,
   comment on the issue in Spanish, add `needs-approval` to it, and stop.
7. Otherwise push the branch; part 2 continues on it.

Never merge, never push to `main`, never touch `.github/workflows/` (GitHub refuses the push), never touch the rest of `.github/`, deploy scripts or infrastructure unless the approved proposal says so, and never create or push `prod-*` tags.
