# ADR: Autonomous agent workflow (agent kit {{KIT_TAG}})

- Status: accepted
- Date: {{DATE}}

## Context
We want proposals, implementation, review and staging deploys to run autonomously, with a
person deciding only what gets built and what reaches production.

## Decision
Adopt `zCanek/agent-kit` {{KIT_TAG}}, pinned by commit SHA in `.github/workflows/agent.yml`.
- Two approvals per change: `/aprobar` on the proposal (or bug), by the approver or by Duet
  when the approver asks it (`approval_apps`), and a production tag signed with the approver's
  SSH key, verified by the server before deploying. Only the tag reaches production.
- The agent acts as this company's GitHub App (Contents, Pull requests, Issues, Commit
  statuses; never Actions, Workflows or Administration) and runs on this company's Claude
  subscription token.
- Closed list that always needs approval, limits and lanes: `docs/agent/README.md`.

## Consequences
- The kit changes only through a reviewed bump PR merged by the approver.
- Nothing the agent can push deploys to production by itself; staging is automatic.
- Every optional piece has a manual switch (repository variables `*_ENABLED`).
