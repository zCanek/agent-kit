---
name: instalar
description: Onboard a repository, new or existing, into the autonomous agent workflow of the agent kit (proposals, /aprobar, lanes, reviews, staging, signed production tags). Use when asked to install, set up, incorporate or "instalar" the agent system in a repo. Run it inside that repo, in a Claude Code session of the Claude account that will pay for that repo's agent work.
---

# Instalar el flujo agéntico en un repo

You install `zCanek/agent-kit` in the current repo. You talk to the person in Spanish (es-MX);
files you write are in English unless they are read in GitHub by people (labels, issues).

## Fixed rules
- **Never create accounts, GitHub Apps, secrets, tokens, keys or repository variables
  yourself**, never paste secret values anywhere, never edit DNS. These are on the closed list:
  print the exact human steps (from `docs/onboarding.md` in the kit) and verify afterwards.
- Never push to the default branch. Everything you write goes on a branch `agent-setup` and
  one PR the person merges.
- Never copy code from another repo. Never change the product's code in this skill.
- Ask at most 5 questions in total, in one message, only what you cannot detect.
- Installing labels with `gh label create --force` is allowed (not on the closed list).

## Where things are
Templates: the `templates/` directory of this plugin (`${CLAUDE_PLUGIN_ROOT}/templates/`, i.e.
`../../templates/` from this file). Kit docs: `https://github.com/zCanek/agent-kit/tree/main/docs`.
Kit version: the newest tag, `gh api repos/zCanek/agent-kit/tags --jq '.[0].name'`, and its
commit, `gh api repos/zCanek/agent-kit/commits/<tag> --jq .sha` (40 hex characters).

## Checklist (in order)

1. **Detect.** New or existing: `git log --oneline | wc -l`, test files, CI workflows, package
   manager and runtime files (`package.json`, `pnpm-lock.yaml`, `.nvmrc`, `pyproject.toml`,
   `uv.lock`…), Spec Kit (`.specify/`), deploy files (compose, Dockerfile, deploy workflows).
2. **Map (read-only).** Write `docs/agent/project-map.md`: stack, how to build, test, lint and
   deploy (exact commands, verified by running the safe ones), where staging and production
   live, fragile areas (no tests, money, auth, data migrations). Do not change anything else
   yet.
3. **Ask** (≤ 5, one message): who approves (`APPROVER_LOGIN`), which company pays (selects
   the GitHub App and Claude account), contributors, deploy target and staging URL, and the
   quality gates if you could not detect them. Skip what you already know.
4. **Context.** If there is no `AGENTS.md`, propose a short one (project, layout, commands,
   hard rules). If the repo uses Spec Kit and has a constitution, propose a MINOR amendment
   with `/speckit-constitution` adding the agent workflow section; if it has none, propose one.
5. **Safety net.** If there are no tests or no CI, say so: the first proposals must be only
   that (tests for the critical paths, a CI workflow running the gates). Note it in
   `docs/agent/backlog.md`.
6. **Files** on branch `agent-setup`, from the templates:
   - `.github/workflows/agent.yml` from `agent.yml`, placeholders filled (table below).
   - `.github/workflows/kit-sha.yml` from `kit-sha.yml` (no placeholders): CI that fails when
     a `uses:` SHA of the kit differs from `kit_sha`. Add `kit-sha` to `{{REQUIRED_CHECKS}}` and,
     if the repo has branch protection, tell the person to make it a required check.
   - `.github/workflows/release.yml` from `release.yml`, only if production deploys to a server
     the person controls; otherwise skip it and say why.
   - `docs/agent/README.md` (`agent-README.md`), `docs/agent/state/README.md`
     (`state-README.md`), `docs/proposals/TEMPLATE.md` (`PROPOSAL_TEMPLATE.md`),
     `docs/proposals/rejected.md`, `.github/PULL_REQUEST_TEMPLATE/agent.md` (`agent-pr.md`),
     an ADR from `adr-agent.md` in the repo's decisions folder (create `docs/decisions/` if
     none), and merge `renovate-kit.json` into the Renovate config (create one if none).
   - Labels: for each entry of `labels.json`,
     `gh label create "<name>" --color <color> --description "<description>" --force`.
7. **Human steps.** Print the checklist from the kit's `docs/onboarding.md`, filled for this
   repo (app name, secret names, variable values). Wait until the person says it is done.
8. **Verify** and report each item as ok / falta:
   - `gh variable list` shows `APPROVER_LOGIN` and `AGENT_ENABLED`; `gh secret list` shows
     `CLAUDE_CODE_OAUTH_TOKEN`, `AGENT_APP_ID`, `AGENT_APP_PRIVATE_KEY`.
   - `gh label list` has the 8 labels.
   - The caller's `uses:` SHA equals `kit_sha`: the `kit-sha` check passed on the `agent-setup` PR.
   - Drill: un `/aprobar` de una cuenta que no es el aprobador se ignora (ask a contributor to
     comment it on a test proposal PR, check the run decided `ignore`).
   - Drill: Duet aprueba solo cuando el aprobador se lo pide (with `AGENT_ENABLED=false`): ask
     Duet to comment `/aprobar` on a test proposal PR, read the comment with
     `gh api repos/<repo>/issues/comments/<id> --jq '.user.login, .performed_via_github_app.slug'`.
     If the author is the approver and there is an app slug, put that slug in `approval_apps`;
     if there is no slug, Duet cannot be told apart from the approver: say so and leave `[]`.
   - Drill: un tag sin firma es rechazado por el servidor (only if `release.yml` was
     installed: push `prod-<now>` unsigned, check the deploy job failed at the server).
9. **Baseline.** Write the initial diagnosis to `docs/agent/backlog.md` (one line per finding,
   with evidence). At most 6 proposals a day enter the cycle; the weekly auditor picks from it.

## Placeholders

| Placeholder | Value |
| --- | --- |
| `{{KIT_SHA}}` | Commit SHA (40 hex) of the kit tag. Same value in `uses:` and `kit_sha`. |
| `{{KIT_TAG}}` | That tag, e.g. `v1.0.0` (a comment, read by Renovate). |
| `{{APPROVAL_APPS}}` | JSON array of app slugs that may post the approver's `/aprobar` (the app Duet comments through, found with the Duet drill); `[]` until then. Never the agent's app. |
| `{{CONTRIBUTORS}}` | JSON array of GitHub logins, e.g. `["octocat"]`; `[]` if none. |
| `{{NODE_VERSION_FILE}}` | e.g. `.nvmrc` or `web/.nvmrc`; empty for no Node. |
| `{{PYTHON_VERSION}}` | e.g. `3.12`; empty for no Python. |
| `{{SETUP}}` | One line that installs dependencies, e.g. `corepack enable && pnpm install --frozen-lockfile`. |
| `{{GATES}}` | Quality gate commands, one per line (indent each line like the first). |
| `{{REQUIRED_CHECKS}}` | Check names that must pass before an agent PR merges, one per line, e.g. `ci / web`. |
| `{{SECURITY_PATHS}}` | Globs that trigger the security reviewer, one per line: auth, access policies, migrations, deploy, `.github/**`. |
| `{{UI_PATHS}}` | Globs of UI files, one per line; empty if no UI. |
| `{{MODELS}}` | JSON. Thorough (a Max plan): `{"spec":"claude-opus-5-5","spec_l":"claude-opus-5-5","build":"claude-sonnet-5-5","review":"claude-sonnet-5-5","digest":"claude-haiku-5-5"}`; lean (a Pro plan): `{"spec":"claude-sonnet-5-5","spec_l":"claude-opus-5-5","build":"claude-sonnet-5-5","review":"claude-sonnet-5-5","digest":"claude-haiku-5-5"}`. |
| `{{STAGING_URL}}` | Staging base URL; empty disables the UI reviewer. |
| `{{AUDIT_TOOLS}}` | Non-AI audit commands, one per line (dependency audit, coverage, linters, Lighthouse, axe). |
| `{{AGENT_BOT}}` | The app's bot login, e.g. `acme-agent[bot]`. |
| `{{DEPLOY_WORKFLOW}}` | Name (the `name:` line) of the workflow that deploys staging; the UI review runs after it. |
| `{{SENSITIVE_PATHS}}` | Space-separated paths listed in the release summary when they change, e.g. `infra scripts .github`. |
| `{{DEPLOY_USER}}` | Server user whose forced-command key deploys production. |
| `{{DATE}}` | Today, `YYYY-MM-DD`. |

Multi-line values go under the `|` with the same indentation on every line. After filling,
check there is no `{{` left: `grep -n '{{' .github/workflows/agent.yml`.
