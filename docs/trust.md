# Trust model

## Who can change the kit
Only the owner of `zCanek/agent-kit`, by hand, on their own machine. No agent, Duet, scheduled
task or GitHub App writes to this repo. It is public so every consumer can read exactly what
runs; it has no secrets.

## How repos consume it
- Each repo's caller pins the reusable workflow by **commit SHA**
  (`uses: zCanek/agent-kit/.github/workflows/agent.yml@<40 hex> # vX.Y.Z`) and passes the same
  SHA as `kit_sha`, so the prompts and scripts come from the same commit as the workflow.
- Prompts are read from that pinned checkout (`.agent-kit/`), never from the branch under work:
  an agent PR cannot change its own instructions.
- A tag can be moved; a SHA cannot. Tags are only labels for people and Renovate.

## Updating a repo to a new kit version
1. Renovate lists the new version in its dependency dashboard (it opens nothing by itself).
2. The repo's approver ticks it; Renovate opens one PR updating `uses:` and `kit_sha` together.
3. The approver reads `CHANGELOG.md` for the versions in between and merges the PR by hand.
   The agent's review job does not merge it (it only merges `agent/*` branches).

## What protects production
The server deploys only a `prod-*` tag signed with a key listed in its own
`/etc/<project>/allowed_signers`, whose commit is on `main` and newer than the last deployed
tag. That file and the signing key never live in GitHub, so nothing with write access to the
repo (the agent app, a collaborator, a compromised token) can deploy by itself.
