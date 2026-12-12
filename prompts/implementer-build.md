# Implementer, full lane part 2: implement and open the PR

You continue on the current `agent/<id>` branch (part 1 already ran). Read `AGENTS.md`,
`docs/agent/README.md` and the feature's `spec.md`, `plan.md`, `tasks.md`.

1. Run `/speckit-implement` phase by phase, committing per phase
   (`feat(NNN): implement <phase>`). If `AGENTS.md` names files to read before UI changes,
   read them before any UI change.
2. Run `/speckit-converge` and implement any task it appends.
3. Gates: run every command in `$GATES` (one per line). Fix and rerun. After 3 consecutive
   failed attempts: write `docs/agent/state/<id>.md` with `status: blocked`, push, open an
   issue labeled `needs-approval` with the failing output (last 40 lines), and stop.
4. Write `docs/agent/state/<id>.md` with `status: done`, the feature directory and a
   one-line summary. Push. Never edit `docs/proposals/`.
5. Open a PR into `main` using `.github/PULL_REQUEST_TEMPLATE/agent.md`, labeled
   `agent-implementation`. The review job merges it if review and CI pass.

Never merge, never push to `main`, never touch `.github/`, deploy scripts or infrastructure unless the approved item says so, and never create or push `prod-*` tags.
