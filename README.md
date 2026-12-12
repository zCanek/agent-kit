# agent-kit

## Qué es
Un flujo de trabajo para que agentes de Claude propongan, construyan y mejoren un repo, con
dos aprobaciones humanas: `/aprobar` en la propuesta y un tag de release firmado para
producción. Se instala en cualquier repo, nuevo o existente, con una skill.

## Install
In a Claude Code session opened in the target repo, logged in with the Claude account that
pays for that repo's agent work:

```
/plugin marketplace add zCanek/agent-kit
/plugin install agent-kit@agent-kit
/agent-kit:instalar
```

The skill maps the repo, writes the caller workflow (`.github/workflows/agent.yml`), and
gives you the exact human steps (GitHub App, secrets, variables, signing key). It never
creates accounts, apps or secrets itself.

## What is in here
- `.github/workflows/agent.yml`: the reusable workflow (approve, propose, implement,
  review, ui-review, audit, digest).
- `prompts/`: one prompt per agent role. Read from the kit at the pinned SHA, never from
  the repo under work.
- `scripts/`: small bash tools with tests in `tests/` (`bash tests/run.sh`).
- `plugins/agent-kit/`: the Claude Code plugin with the `instalar` skill and templates.

## Versioning
Semver tags (`vX.Y.Z`), notes in `CHANGELOG.md`. Callers pin the reusable workflow by
commit SHA with the tag as a comment, and pass the same SHA as `kit_sha`. Renovate opens
the bump PR; the repo's approver merges it after reading the changelog.

## Trust
This kit runs with each consumer's secrets. See `docs/trust.md` for who may change it and
how consumers protect themselves.
