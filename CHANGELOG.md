# Changelog

## Unreleased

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
