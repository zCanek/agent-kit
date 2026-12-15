# Changelog

## Unreleased

## v2.2.0 — 2026-12-14
Bump `uses:` and `kit_sha`. If you approve ideas of size M or L, check that
`git ls-files .claude | grep speckit` prints something (see below).
- **User docs in Spanish:** `docs/guia-de-uso.md`, `docs/referencia.md`,
  `docs/problemas-frecuentes.md` and `docs/actualizar.md`; README, onboarding and trust rewritten.
  `tests/test-docs.sh` fails when an input, default, label, variable, secret, job or link drifts.
- **Base review looks for bugs with `/code-review`** (built into Claude Code) before it checks
  the proposal and the constitution. Only a confirmed bug that the PR adds blocks the merge.
- **UI review uses Impeccable's detector and rubric**, checked out at a pinned commit. The new
  `scripts/ui-capture.mjs` takes the screenshots and runs the detector at 1440 and 390 px. If it
  cannot capture a page, the reviewer opens an issue instead of reviewing from the source code.
- **The full lane stops with a clear reason** when the repo has no `speckit-*` skills committed.
  Before, Claude ran without them.
- `/agent-kit:instalar` detects hosts that publish every merge to `main`, missing Spec Kit skills
  and checks that do not run on every PR; puts CI changes in the install PR (the agent cannot
  make them later); offers an update when the kit is already installed; and ends only after one
  idea goes from issue to merged PR.

## v2.1.7 — 2026-12-13
Bump `uses:` and `kit_sha`.
- Every new proposal (from an `idea`, a `bug` or the weekly audit) ends with `@<approver>`, so
  GitHub notifies the approver at once (GitHub Mobile push). Duet still checks every few hours.

## v2.1.6 — 2026-12-13
Bump `uses:` and `kit_sha`. Optional: copy the new line under "Limits" in
`templates/agent-README.md` into the repo's `docs/agent/README.md`.
- The auditor proposed CI changes the agent cannot build: its app has no Workflows permission,
  so any push under `.github/workflows/` is refused. The audit and propose skills now keep
  workflow changes out of what the agent builds; the auditor lists them in the backlog as manual.

## v2.1.5 — 2026-12-13
Bump `uses:` and `kit_sha`.
- The branch check added in v2.1.3 failed every implementer run, even when the PR was open:
  claude-code-action removes git's credentials when it ends, so `git ls-remote` could not read
  the remote. It asks the GitHub API with the agent's token now.

## v2.1.4 — 2026-12-13
Bump `uses:` and `kit_sha`.
- The implementer never got its task (since v2.0.0): its three prompts were plain YAML scalars,
  and ` #` starts a comment, so `Issue #<n>, id …, approved proposal in …` reached Claude as just
  `… Issue`. Claude ended in seconds without a branch. The prompts are folded scalars now, and a
  test reads the parsed prompts.

## v2.1.3 — 2026-12-13
Bump `uses:` and `kit_sha`.
- The implementer did nothing when a merged agent PR started it: claude-code-action treated the
  run as an untrusted PR (the agent's bot has no confirmed write access) and denied every
  command. The implementer works on `main`, so its steps set `restrict_untrusted_prs: "false"`.
- A Claude step that ends without pushing `agent/<id>` now fails the job, which comments on the
  issue with the run link (`needs-attention`), instead of passing in silence.

## v2.1.2 — 2026-12-13
Bump `uses:` and `kit_sha` (the caller already grants `actions: read`).
- The merge still waited until timeout: `gh pr checks` also reads each check's workflow name,
  which needs `actions: read`; the review job now asks for it.
- `wait-checks.sh` prints why `gh pr checks` failed instead of waiting in silence.

## v2.1.1 — 2026-12-12
Bump `uses:` and `kit_sha`, and add to the caller's `permissions:` `checks: read`,
`statuses: read` and `pull-requests: read`.
- The merge never happened: `wait-checks.sh` ran with the agent app's token, which has no Checks
  permission, so it saw only commit statuses, never the required check runs, and waited until
  the 40-minute timeout (`needs-attention`). It now runs with the Actions token, and the review
  job asks for `checks`, `statuses` and `pull-requests` read.

## v2.1.0 — 2026-12-12
Bump `uses:` and `kit_sha` together; rename the input.
- Duet is recognized by its **app**, not a bot login: it comments with the approver's own
  account marked "via Claude" (`performed_via_github_app.slug == "claude"`). Input `duet_bot`
  becomes `duet_app` (e.g. `claude`); a `/aprobar` from the approver's account counts when it is
  typed or posted through that app. Comments by the Claude app's own bot do not count.

## v2.0.0 — 2026-12-12
The whole cycle now lives on one issue, and Duet can approve. Breaking: see "Migrating".
- **Proposals are a comment on the issue**, not a PR. `idea` or `bug` → the agent comments a
  proposal (a diagnosis for bugs) and labels the issue `proposal`; comments revise it in place.
- **`/aprobar` goes on the issue**, typed by the approver or posted by Duet's bot (new input
  `duet_bot`, e.g. `claude[bot]`: Duet comments through the Claude GitHub App). The agent labels
  the issue `approved` (replaces `bug-approved`) only if the proposal was not edited after the
  `/aprobar`. Duet can also open ideas and bugs and correct proposals.
- **One PR per change**: the implementer saves the approved proposal as
  `docs/proposals/P-<n>.md` inside its PR, which says `Fixes #<n>`; ids are `P-<issue>` and
  `B-<issue>`. A crash comments on the issue instead of opening a new one.
- **Roles are skills** of the plugin (`plugins/agent-kit/skills/agent-*`), usable by hand too;
  `prompts/` is gone (the radar task moved to `docs/radar-task.md`).
- Removed: proposal PRs, `proposal-guard.sh`, `proposal-cap.sh` and the daily cap,
  `approval_apps`, `docs/proposals/TEMPLATE.md` and `rejected.md` (reject = close the issue as
  not planned). The weekly audit opens at most 3 issues with a ready proposal.
- `kit-sha.yml` runs on every PR (it is a required check).

### Migrating from v1
1. Bump `uses:` and `kit_sha`; replace `approval_apps` with `duet_bot: "claude[bot]"` (or `""`).
2. Labels: `gh label create approved --color 0e8a16 --description "Aprobado: en la cola del agente"`,
   then delete `bug-approved`.
3. Close any open proposal PR; label its source issue `idea` again to get the proposal there.
4. Remove the `paths:` lines from `.github/workflows/kit-sha.yml`.

## v1.0.4 — 2026-12-12
Bump `uses:` and `kit_sha` together.
- New input `approval_apps` (default `[]`): GitHub App slugs that may post the approver's
  `/aprobar` for them, so Duet can approve proposals and bugs when asked in the chat. Only on
  the approver's own account, never the agent's own app; any other app is still ignored.
  Production is unchanged: only a signed `prod-*` tag deploys.
- `docs/duet-rules.md`: rule 1 lets Duet comment `/aprobar` only when asked in the chat.
- `instalar`: placeholder `{{APPROVAL_APPS}}` and a Duet drill that finds the app slug.

## v1.0.3 — 2026-12-12
Bump `uses:` and `kit_sha` together.
- Every job strips spaces and line breaks from `CLAUDE_CODE_OAUTH_TOKEN` before using it
  (`scripts/clean-token.sh`) and warns when it had them: a token copied from a terminal often
  carries a line break, and the API then rejects every run in milliseconds.
- Failure reports (and the implementer's crash issue) add the reason: the API error message
  (usage limit, invalid token…) or the result type (turn limit…), one line, never the
  conversation (`scripts/claude-error.sh`).

## v1.0.2 — 2026-12-12
Bump `uses:` and `kit_sha` together.
- `propose`, `review`, `ui-review` and `audit` report a failed run (timeout, turn limit, usage
  limit, API error) with the run link: `propose` comments on the issue or proposal PR and labels
  it `needs-attention`, `review` does the same on the PR, `ui-review` and `audit` open a
  `needs-attention` issue. Before, a Claude failure there left no trace outside Actions.
- New template `kit-sha.yml`, installed by `/agent-kit:instalar`: a CI job `kit-sha` that fails
  when any workflow pins the kit's `uses:` to a SHA other than its `kit_sha` (or to a tag).

## v1.0.1 — 2026-12-12
Fixes from the first full review. Bump `uses:` and `kit_sha` together.
- A bug counts as approved only when the agent app added `bug-approved` (after the approver's
  `/aprobar`); a label added by anyone else no longer starts the bug lane.
- `/aprobar` approves only a PR labeled `proposal` or an issue labeled `bug`; the proposal is
  merged with `--match-head-commit` and only if it changes nothing outside `docs/proposals/`
  and nothing was pushed after the approval (`scripts/proposal-guard.sh`).
- The review job merges only PRs opened by the agent app from this repo, and still labels
  `needs-attention` when a review step crashes.
- One change at a time no longer depends on the model: any open `agent/*` PR blocks the queue,
  and the implementer labels its PR itself. A merged agent PR starts the next item; a crashed
  run opens a `needs-attention` issue.
- Proposal writing is queued per issue, so a burst of ideas or corrections is not dropped;
  the audit has its own queue.
- `wait-checks.sh` fails closed: no checks, or a `gh` error, never counts as passed.
- `release-sign.sh` shows the commits and sensitive files that change and asks to type
  `firmar` (`--yes` skips it).
- Every Claude step declares its tools and may write to `$RUNNER_TEMP`; all accept events
  started by the agent app (`allowed_bots`).

## v1.0.0 — 2026-12-12
First release.
- Reusable workflow `.github/workflows/agent.yml` (`workflow_call`) with jobs `approve`,
  `propose`, `implement`, `review`, `ui-review`, `audit` and `digest`.
- `/aprobar` counts only from the approver and only when typed by a person (no
  `performed_via_github_app`); contributors may request ideas and bugs and correct proposals.
- Three lanes: bug (`bug-approved`, id `B-<issue>`), small (`size: S`, TDD on the acceptance
  criteria) and full (`size: M/L`, Spec Kit with an analyze gate and converge). Bugs first,
  one change at a time, at most 6 new proposals per repo per day.
- Review: spec compliance and quality always; security review when security paths change;
  UI review on staging after the deploy when UI paths change. Merge only with every review
  and every required check green, never waiting on its own workflow.
- Signed production tags: `release-sign.sh` (approver) and `verify-release.sh` (server):
  signature, `main` ancestry, no renamed or replayed tags; rollback is a new tag.
- Weekly auditor (non-AI tools first, then the radar) and a Monday usage table in the digest.
- Claude Code plugin `agent-kit` with the `instalar` skill, templates (caller, release, labels,
  proposal and PR templates, ADR, Renovate block) and docs (`trust`, `onboarding`, `duet-rules`).
