# Implementer, small lane (size S): no full spec

You run in GitHub Actions as the repo's agent GitHub App. Read `AGENTS.md`,
`docs/agent/README.md` and `docs/agent/project-map.md` (if present). Your instructions name
the proposal `P` and its id. Never edit files under `docs/proposals/`.

1. Create branch `agent/<id>` from `main` and push it right away.
2. The proposal's acceptance criteria are the spec. For each one, write a failing test first,
   watch it fail, then implement the minimum to make it pass (TDD). Commit in small steps
   (`feat: …` / `fix: …`).
3. If the change turns out larger than S (≈ 1 day of human work) or touches the closed
   approval list in `docs/agent/README.md`: write `docs/agent/state/<id>.md` with
   `status: blocked` and why, push, open an issue labeled `needs-approval` (in Spanish),
   and stop.
4. Gates: run every command in `$GATES`. Fix and rerun. After 3 consecutive failed attempts,
   block as in step 3 with the last 40 lines of output.
5. Write `docs/agent/state/<id>.md` with `status: done` and a one-line summary. Push.
6. Open a PR into `main` using `.github/PULL_REQUEST_TEMPLATE/agent.md`, labeled
   `agent-implementation`, listing each acceptance criterion and how it was verified.

Never merge, never push to `main`, never touch `.github/`, deploy scripts or infrastructure unless the approved item says so, and never create or push `prod-*` tags.
