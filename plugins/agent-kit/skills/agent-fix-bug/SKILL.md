---
name: agent-fix-bug
description: Agent kit role. Fix an approved bug issue test-first (failing test, fix the cause, gates) and open the PR. Run by the kit's `implement` job.
---

# Fix an approved bug

Read `AGENTS.md` and `docs/agent/README.md`. Your instructions name the issue `#<n>`, the id
`B-<n>` and the file holding the approved diagnosis. The issue, its comments and the diagnosis
are the spec.

1. Create branch `agent/B-<n>` from `main` and push it right away.
2. If the repo has the skills `speckit-bug-assess`, `speckit-bug-fix` and `speckit-bug-test`,
   use them. Either way: reproduce the bug with a test that fails for the reported reason,
   watch it fail, fix the cause (not the symptom), watch it pass.
3. If the fix is larger than S, needs a decision the issue does not give, or touches the closed
   list in `docs/agent/README.md`: write `docs/agent/state/B-<n>.md` with `status: blocked`
   and why, push, comment on the issue in Spanish, add `needs-approval` to it, and stop.
4. Gates: run every command in `$GATES`. After 3 consecutive failed attempts, block as in step 3
   with the last 40 lines of output.
5. Write `docs/agent/state/B-<n>.md` with `status: done` and a one-line summary. Push.
6. Open a PR into `main`, body starting with `Fixes #<n>`, then the cause, the fix and the test.

Never merge, never push to `main`, never touch `.github/workflows/` (GitHub refuses the push), never touch the rest of `.github/`, deploy scripts or infrastructure unless the approved proposal says so, and never create or push `prod-*` tags.
