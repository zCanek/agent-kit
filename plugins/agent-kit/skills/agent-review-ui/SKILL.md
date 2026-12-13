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
3. Write a throwaway Playwright script in `$RUNNER_TEMP` (never in the repo). If
   `$STAGING_BASIC_AUTH` is set (`user:password`), pass it as `httpCredentials`. Log in the
   way `docs/agent/project-map.md` or the repo's e2e tests do, if staging needs it. Screenshot
   each route at 1440 px and 390 px wide.
4. Look at every screenshot. If the Impeccable skill is installed, use its critique.
5. Serious = broken layout, unreadable or overlapping text, a design-system violation, or a
   regression in a daily-use screen. Anything else is not worth an issue.
6. Only if something is serious: find the merged PR
   (`gh api repos/{owner}/{repo}/commits/<sha>/pulls`) and open one issue titled
   `UI en staging: <short sha>`, labeled `needs-attention`, in Spanish: what is wrong, on
   which route and width, which rule it breaks, and the PR link. Otherwise do nothing.

Never print `$STAGING_BASIC_AUTH` or put it in a file, issue or comment.
