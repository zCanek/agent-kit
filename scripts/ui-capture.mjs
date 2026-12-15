#!/usr/bin/env node
// Opens each route of staging at 1440 and 390 px wide, saves a full-page screenshot and the
// findings of the Impeccable detector, and prints one line per capture. The detector reads the
// open page over DevTools, so pages behind a password or a login work and no credential goes in
// a URL or a file.
// Usage: ui-capture.mjs <out-dir> <route>...      (a route is a path such as /orders)
// Env: STAGING_URL, PLAYWRIGHT_DIR (folder whose node_modules has playwright), IMPECCABLE (path
//      of its launcher), STAGING_BASIC_AUTH (user:password, optional), STORAGE_STATE (Playwright
//      storage state file of a logged-in session, optional).
// Writes: <n>-<width>.png and <n>-<width>.json in <out-dir>.
// Exit: 0 captured everything | 1 bad usage, a page did not load, or the detector did not run.
import { execFileSync } from "node:child_process";
import { mkdirSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import path from "node:path";

const [outDir, ...routes] = process.argv.slice(2);
const { STAGING_URL, PLAYWRIGHT_DIR, IMPECCABLE, STAGING_BASIC_AUTH, STORAGE_STATE } = process.env;
if (!outDir || routes.length === 0 || !STAGING_URL || !PLAYWRIGHT_DIR || !IMPECCABLE) {
	console.error("usage: ui-capture.mjs <out-dir> <route>...  (needs STAGING_URL, PLAYWRIGHT_DIR, IMPECCABLE)");
	process.exit(1);
}
const { chromium } = createRequire(path.resolve(PLAYWRIGHT_DIR, "package.json"))("playwright");
const port = process.env.DEVTOOLS_PORT || "9222";

const context = { storageState: STORAGE_STATE || undefined };
if (STAGING_BASIC_AUTH) {
	const colon = STAGING_BASIC_AUTH.indexOf(":");
	context.httpCredentials = {
		username: STAGING_BASIC_AUTH.slice(0, colon),
		password: STAGING_BASIC_AUTH.slice(colon + 1),
		origin: new URL(STAGING_URL).origin,
	};
}

// The detector exits 2 when it has findings; the JSON is on stdout either way.
function detect() {
	try {
		return JSON.parse(execFileSync(IMPECCABLE, ["detect", "--cdp", port, "--json"], { encoding: "utf8" }) || "[]");
	} catch (e) {
		if (e.status === 2) return JSON.parse(e.stdout);
		throw new Error(`detector did not run: ${e.stderr || e.message}`);
	}
}

mkdirSync(outDir, { recursive: true });
let failed = false;
const browser = await chromium.launch({ args: [`--remote-debugging-port=${port}`] });
for (const [i, route] of routes.entries()) {
	for (const [width, height] of [[1440, 900], [390, 844]]) {
		const ctx = await browser.newContext({ ...context, viewport: { width, height } });
		const name = `${i + 1}-${width}`;
		try {
			const page = await ctx.newPage();
			const res = await page.goto(new URL(route, STAGING_URL).href, { waitUntil: "load" });
			await page.waitForLoadState("networkidle", { timeout: 10000 }).catch(() => {});
			if (!res || !res.ok()) throw new Error(`HTTP ${res ? res.status() : "no response"}`);
			await page.screenshot({ path: path.join(outDir, `${name}.png`), fullPage: true });
			const overflow = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
			const findings = detect();
			writeFileSync(path.join(outDir, `${name}.json`), JSON.stringify(findings, null, 1));
			console.log(`ok ${route} ${width}px -> ${name}.png, ${findings.length} findings, horizontal overflow ${Math.max(0, overflow)}px, ended at ${new URL(page.url()).pathname}`);
		} catch (e) {
			failed = true;
			console.log(`FAILED ${route} ${width}px: ${e.message.split("\n")[0]}`);
		}
		await ctx.close();
	}
}
await browser.close();
process.exit(failed ? 1 : 0);
