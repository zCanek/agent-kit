# Onboarding: the human steps

The `instalar` skill writes the files and prints this list filled for your repo. Do these by
hand; the skill verifies them afterwards.

## 1. GitHub App (one per paying company, reused across its repos)
- Create it under the account that owns the repos (Settings → Developer settings → GitHub
  Apps). No webhook. Permissions, **read and write**: Contents, Pull requests, Issues, Commit
  statuses. Nothing else: **never** Actions, Workflows or Administration.
- Install it **only** on that company's repos.
- Note the App ID and generate a private key.

## 2. Claude token (one per paying account)
On a machine logged into the paying Claude account: `claude setup-token`. For a second account
on the same machine use its own config directory, e.g.
`CLAUDE_CONFIG_DIR=~/.claude-work claude setup-token`.

## 3. Repository secrets
`CLAUDE_CODE_OAUTH_TOKEN`, `AGENT_APP_ID`, `AGENT_APP_PRIVATE_KEY`; `STAGING_BASIC_AUTH`
(`user:password`) if staging has basic auth; for production `PROD_SSH_KEY`, `VPS_HOST`,
`VPS_KNOWN_HOSTS`.

## 4. Repository variables
| Variable | Value |
| --- | --- |
| `APPROVER_LOGIN` | GitHub login whose `/aprobar` counts |
| `AGENT_ENABLED` | `true` to turn the agent on |
| `DEPLOY_ENABLED` | `true` to let signed tags deploy production |
| `AUDIT_ENABLED` | `true` for the weekly audit (off at first) |
| `SECURITY_REVIEW_ENABLED` | on unless set to `false` |
| `UI_REVIEW_ENABLED` | `true` once staging and `UI_PATHS` are set |

## 5. Production signing (only if `release.yml` was installed)
- On your machine: `ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_release -C release`
  (with a passphrase). Keep it off every server and out of GitHub.
- On the server, as root: write `/etc/<project>/allowed_signers` with one line,
  `<your email> <contents of id_ed25519_release.pub>`, owned by root, mode 644.
- The server's deploy script runs the kit's `verify-release.sh` before deploying, and the
  forced-command key passes it only the tag name.
- Release: `RELEASE_SIGNING_KEY=~/.ssh/id_ed25519_release bash scripts/release-sign.sh <repo>`
  from a kit checkout. Rollback: the same with an older commit of `main`.

## 6. Renovate
Dependency dashboard only (`dependencyDashboardApproval: true`); the kit block from
`renovate-kit.json` keeps `uses:` and `kit_sha` in one PR.

## 7. Notifications
GitHub Mobile with notifications on for the approver account: that is how urgent items reach
you first. Duet is for the morning summary and conversation (`duet-rules.md`).

## 8. Drills (the skill runs them with you)
- Un `/aprobar` de una cuenta que no es el aprobador se ignora.
- La app de Duet (`duet_app`, normalmente `claude`), y un `/aprobar` de Duet aprueba.
- Un tag sin firma es rechazado por el servidor.
