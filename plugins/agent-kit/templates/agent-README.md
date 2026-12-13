# Agent workflow

This repo runs the agent kit (`zCanek/agent-kit`, version pinned in
`.github/workflows/agent.yml`). The agent proposes, builds, reviews and deploys to staging;
a person decides what gets built and what reaches production.

## The cycle, all on one issue
1. **Ask.** Label an issue `idea` or `bug` (or ask Duet to open it).
2. **Proposal.** The agent comments a proposal on that issue (for a bug, a diagnosis) and labels
   it `proposal`. Comment on the issue to change it; the agent rewrites its proposal.
3. **Approve.** Comment `/aprobar` on the issue, or ask Duet to. The agent labels it `approved`
   and it enters the queue. A proposal edited after the `/aprobar` is not built.
4. **Build.** The agent opens one PR (`agent/P-<n>` or `agent/B-<n>`, `Fixes #<n>`) with the
   proposal saved in `docs/proposals/P-<n>.md`, the code and the tests.
5. **Review and merge.** Spec and quality review always, security review on sensitive paths,
   every required check green: then it squash-merges and the issue closes. Staging deploys.
6. **Production.** Only the approver: `release-sign.sh` from the kit, on their own machine,
   pushes a `prod-YYYYMMDD-HHMM` tag signed with their SSH key; the server verifies it before
   deploying. Rollback: sign a new tag on an older commit of `main`.

To reject a proposal, close the issue as **not planned**; the agent will not propose it again.

## Who counts
- `/aprobar`: from the approver's account, typed by hand or posted by Duet when they ask it
  (Duet comments with their account, marked "via Claude": `duet_app` in the workflow). Never
  the agent itself, never anyone else.
- Ideas, bugs and corrections: the approver (also through Duet) and the contributors listed in
  the workflow.
- Production: only the approver's signing key. Duet never has it.

## Lanes
| Work | What the agent does |
| --- | --- |
| Bug (`B-<n>`) | Failing test, fix the cause, gates, PR |
| Small idea (`size: S`) | Acceptance criteria as tests, TDD, gates, PR |
| Full idea (`size: M`/`L`) | Spec Kit specify → plan → tasks → analyze → implement → converge, gates, PR |

Bugs go first. One change at a time: while an agent PR is open, nothing new starts.

## Always ask first (closed list)
- Paid services or plan upgrades.
- Migrations, changes or deletion of real data.
- DNS, domains, secrets and credentials.
- Creating accounts in external services.
- A full spec that grew more than 2x the approved size or touches any item above.

The agent comments on the issue, labels it `needs-approval`, writes
`docs/agent/state/<id>.md` with `status: blocked` on its branch, and stops. To retry, delete
the branch `agent/<id>`.

## Limits
- The agent cannot change `.github/workflows/` (its app has no Workflows permission): CI and
  workflow changes are done by a person, through a PR.
- Stop after 3 consecutive failed gate runs on the same task; mark it blocked and report.
- Any failed run comments on its issue or PR with the link and the reason (`needs-attention`).

## Switches (repository variables)
`AGENT_ENABLED` (everything), `DEPLOY_ENABLED` (production), `AUDIT_ENABLED` (weekly audit),
`SECURITY_REVIEW_ENABLED` (on unless `false`), `UI_REVIEW_ENABLED`. Nothing turns off by
itself: cut usage by flipping these by hand.
