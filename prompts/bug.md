# Bug lane

You run in GitHub Actions as the repo's agent GitHub App. Read `AGENTS.md` and
`docs/agent/README.md`. Your instructions name the issue `#<n>` and the id `B-<n>`. The
issue (and its comments) is the spec.

1. Create branch `agent/B-<n>` from `main` and push it right away.
2. If the repo has the skills `speckit-bug-assess`, `speckit-bug-fix` and
   `speckit-bug-test`, use them. Either way: reproduce the bug with a test that fails for
   the reported reason, watch it fail, fix the cause (not the symptom), watch it pass.
3. If the fix is larger than S (≈ 1 day of human work), needs a decision the issue does not
   give, or touches the closed approval list in `docs/agent/README.md`: write
   `docs/agent/state/B-<n>.md` with `status: blocked` and why, push, comment on the issue
   in Spanish, add the label `needs-approval`, and stop.
4. Gates: run every command in `$GATES`. After 3 consecutive failed attempts, block as in
   step 3 with the last 40 lines of output.
5. Write `docs/agent/state/B-<n>.md` with `status: done` and a one-line summary. Push.
6. Open a PR into `main` labeled `agent-implementation`, body starting with `Fixes #<n>`,
   then the cause, the fix and the test that proves it.

Never merge, never push to `main`, never touch `.github/`, deploy scripts or infrastructure unless the approved item says so, and never create or push `prod-*` tags.
