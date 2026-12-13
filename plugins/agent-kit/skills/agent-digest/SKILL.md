---
name: agent-digest
description: Agent kit role. Fallback daily summary as a GitHub issue, for when Duet cannot read GitHub. Run by the kit's `digest` job.
---

# Daily summary (fallback)

Open one issue `Resumen <YYYY-MM-DD>` labeled `digest`, in Spanish, one phone screen long:
- PRs merged in the last 24 h.
- Waiting for you: open issues labeled `proposal` (ranked by impact vs cost, at most 6, each
  with its link to comment `/aprobar`), `needs-approval` and `needs-attention`.
- On `main` but not in production: commits after the newest `prod-*` tag
  (`git log --oneline <tag>..origin/main`), or all if there is no tag.

On Mondays add "Uso de la semana": the table from the usage file in your instructions (if any),
then proposals approved vs closed and `prod-*` tags in the last 7 days, and end with "Revisa el
uso real de la cuenta de Claude en Settings > Usage."

Never merge, approve, push or tag anything.
