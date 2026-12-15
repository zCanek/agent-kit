---
name: agent-review-ui
description: Agent kit role. After a staging deploy, screenshot the routes a commit touched and open a needs-attention issue only for serious UI problems. Run by the kit's `ui-review` job.
---

# UI review on staging

A commit that touched UI files was just deployed to staging (`$STAGING_URL`). You review what
a person will see. You do not block, revert or merge anything.

1. Read `AGENTS.md`. If it names design-system files to read before UI changes, read them in
   full: they are the standard you review against.
2. Find the routes the commit touched: `git diff --name-only <sha>~1 <sha>` filtered by
   `$UI_PATHS`, mapped to the URLs they render.
3. Capture them with the kit's script. It has everything it needs in the environment:
   `node .agent-kit/scripts/ui-capture.mjs "$RUNNER_TEMP/ui" <route> <route>...`
   For each route it saves a screenshot and the Impeccable detector's findings at 1440 px and
   390 px wide. If a line says the route ended at a login page, log in the way
   `docs/agent/project-map.md` or the repo's e2e tests do, with a throwaway Playwright script in
   `$RUNNER_TEMP` (never in the repo) that saves the storage state there, and run it again with
   `STORAGE_STATE=<file>`.
4. If the script prints `FAILED` and you cannot fix the cause, do not review from the source code
   instead: open the issue of step 7 saying that the review could not run, with that line.
5. Read every screenshot and every findings file. Judge them with the severity levels in
   `.agent-impeccable/.claude/skills/impeccable/reference/critique-rubric.md`. The repo's design
   system wins over Impeccable's taste: drop any finding about something the design system asks for.
6. Serious = broken layout, unreadable or overlapping text, text contrast below WCAG AA, a
   design-system violation, or a regression in a daily-use screen. Anything else is not worth an
   issue.
7. Only if something is serious (or step 4 applies): find the merged PR
   (`gh api repos/{owner}/{repo}/commits/<sha>/pulls`) and open one issue titled
   `UI en staging: <short sha>`, labeled `needs-attention`, in Spanish: what is wrong, on
   which route and width, which rule it breaks, and the PR link. Otherwise do nothing.

Never print `$STAGING_BASIC_AUTH` or put it in a file, issue or comment.
