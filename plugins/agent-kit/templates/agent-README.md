# Agent workflow

This repo runs the agent kit (`zCanek/agent-kit`, version pinned in
`.github/workflows/agent.yml`). The agent proposes, builds, reviews and deploys to staging;
a person decides what gets built and what reaches production.

## Two human approvals per change
1. **What to build.** The approver comments `/aprobar` on a proposal PR (`proposal` label) or
   on a bug issue (`bug` label). Only the approver's comment counts: typed by them, or posted
   for them by an app listed in `approval_apps` (Duet, when they ask it in the chat). Any other
   app, the agent itself and anyone else are ignored. The agent then
   merges the proposal exactly as approved (only proposal files, nothing pushed after the
   `/aprobar`) or adds `bug-approved` to the bug; a `bug-approved` label added by anyone else
   does not count.
2. **Production.** The approver runs `release-sign.sh` from the kit on their own machine. It
   shows what changes, asks to type `firmar`, and pushes a tag `prod-YYYYMMDD-HHMM` signed with their SSH key; the server verifies the
   signature before deploying. Rollback: sign a new tag on an older commit of `main`.

Everything between them is autonomous: building, quality gates, review, squash-merge to
`main` (only with every review and CI green) and the staging deploy.

## Who can ask for work
- The approver and the contributors listed in `.github/workflows/agent.yml` may label an issue
  `idea` (becomes a proposal) or `bug`, and may comment on a proposal PR to correct it.
- Anyone else is ignored.

## Lanes
| Work | Started by | What the agent does |
| --- | --- | --- |
| Bug (`B-<issue>`) | `/aprobar` on a `bug` issue → `bug-approved` | Failing test, fix, gates, PR `Fixes #<n>` |
| Small proposal (`size: S`) | `/aprobar` on the proposal PR | Acceptance criteria as tests, TDD, gates, PR |
| Full proposal (`size: M`/`L`) | `/aprobar` on the proposal PR | Spec Kit specify → plan → tasks → analyze → implement → converge, gates, PR |

Approved bugs go before proposals. One change at a time: while an agent PR is open, nothing
new starts.

## Reviews
- Always: spec compliance and code quality.
- When the diff touches security-sensitive paths: a security review (`/security-review`).
- After a staging deploy that touched UI paths: screenshots and a UI critique; serious
  problems open a `needs-attention` issue.

## Always ask first (closed list)
- Paid services or plan upgrades.
- Migrations, changes or deletion of real data.
- DNS, domains, secrets and credentials.
- Creating accounts in external services.
- A full spec that grew more than 2x the approved size or touches any item above.

The agent opens an issue labeled `needs-approval`, writes `docs/agent/state/<id>.md` with
`status: blocked` on its branch, and stops.

## Limits
- At most 6 new proposals per day in this repo; bugs and revisions do not count.
- Stop after 3 consecutive failed gate runs on the same task; mark it blocked and report.

## Lifecycle
A proposal file on `main` is approved (it got there through `/aprobar`) and never changes
afterwards. Progress lives outside it:
- branch `agent/<id>` exists → in progress, or blocked (see `docs/agent/state/<id>.md` on that
  branch and the `needs-approval` issue). To retry a blocked one, delete the branch.
- `docs/agent/state/<id>.md` on `main` with `status: done` → shipped to staging.
- Rejected proposals are closed PRs, logged in `docs/proposals/rejected.md`.

## Switches (repository variables)
`AGENT_ENABLED` (everything), `DEPLOY_ENABLED` (production), `AUDIT_ENABLED` (weekly audit),
`SECURITY_REVIEW_ENABLED` (on unless `false`), `UI_REVIEW_ENABLED`. Nothing turns off by
itself: cut usage by flipping these by hand.
