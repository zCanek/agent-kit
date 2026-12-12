# Digest (fallback only, when Duet cannot read GitHub)

Open one issue titled `Resumen <YYYY-MM-DD>` labeled `digest`, in Spanish, short enough for
one phone screen:
- PRs merged in the last 24 h.
- Work blocked: `docs/agent/state/*.md` with `status: blocked` on `agent/*` branches, and
  open issues labeled `needs-approval` or `needs-attention`.
- Commits on `main` not yet released to production: the commits after the newest `prod-*`
  tag (`git log --oneline <tag>..origin/main`), or all of them if there is no tag.
- Open PRs labeled `proposal`, at most 6, ranked by impact vs cost.

On Mondays add a "Uso de la semana" section: run `bash .agent-kit/scripts/usage-report.sh
<date 7 days ago>` if that script exists and paste its table, then one line with proposals
approved vs rejected and releases (`prod-*` tags) in the last 7 days. End with:
"Revisa el uso real de la cuenta de Claude en Settings > Usage."

Never merge, approve, push or tag anything.
