# agent-kit

## Qué es
Un flujo de trabajo para que agentes de Claude propongan, construyan y mejoren un repo. Todo
pasa en un issue: `idea` o `bug` → el agente comenta una propuesta → `/aprobar` (tuyo, o de
Duet cuando se lo pides) → un PR que se revisa y se fusiona solo. Producción solo con un tag
firmado con tu llave. Se instala en cualquier repo, nuevo o existente, con una skill.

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
- `plugins/agent-kit/skills/agent-*`: one skill per agent role (propose, implement, fix bug,
  review, audit, digest). The workflow reads them from the kit at the pinned SHA, never from
  the repo under work; with the plugin installed you can also run them by hand.
- `scripts/`: small bash tools with tests in `tests/` (`bash tests/run.sh`).
- `plugins/agent-kit/`: the Claude Code plugin: the `instalar` skill, the role skills and templates.

## Versioning
Semver tags (`vX.Y.Z`), notes in `CHANGELOG.md`. Callers pin the reusable workflow by
commit SHA with the tag as a comment, and pass the same SHA as `kit_sha`. Renovate opens
the bump PR; the repo's approver merges it after reading the changelog.

## Trust
This kit runs with each consumer's secrets. See `docs/trust.md` for who may change it and
how consumers protect themselves.
