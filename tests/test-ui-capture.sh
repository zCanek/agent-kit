#!/usr/bin/env bash
# shellcheck disable=SC2016  # fake programs are single-quoted on purpose
cd "$(dirname "$0")/.." || exit 1
# shellcheck source=tests/lib.sh
source tests/lib.sh
T=$(mktemp -d); trap 'rm -r "$T"' EXIT
# Fake Playwright: /missing answers 404, every other route 200. Logs the context options.
mkdir -p "$T/node_modules/playwright"; echo '{}' > "$T/package.json"
cat > "$T/node_modules/playwright/index.js" <<'JS'
const fs = require("fs");
exports.chromium = { launch: async () => ({
	close: async () => {},
	newContext: async (o) => {
		fs.appendFileSync(process.env.LOG, JSON.stringify(o) + "\n");
		let url;
		return { close: async () => {}, newPage: async () => ({
			goto: async (u) => { url = u; const s = u.endsWith("/missing") ? 404 : 200; return { ok: () => s === 200, status: () => s }; },
			waitForLoadState: async () => {}, evaluate: async () => 0, url: () => url,
			screenshot: async ({ path }) => fs.writeFileSync(path, "png"),
		}) };
	},
}) };
JS
fakebin "$T/bin" findings 'echo "[{\"antipattern\":\"low-contrast\"}]"; exit 2'
fakebin "$T/bin" clean 'echo "[]"'
fakebin "$T/bin" broken 'echo "no browser" >&2; exit 1'
run() { # detector, args...
  local d=$1; shift
  LOG="$T/log" PLAYWRIGHT_DIR="$T" IMPECCABLE="$T/bin/$d" STAGING_URL=https://staging.example.com \
    STAGING_BASIC_AUTH="u:p:w" node scripts/ui-capture.mjs "$T/out" "$@" 2>&1
}
out=$(run findings /orders); rc=$?
check "findings (detector exit 2) are saved, not an error" 0 "$rc" 2 "$(grep -c '^ok /orders .* 1 findings' <<<"$out")"
check "a screenshot and a findings file per width" 0 0 "1-1440.json 1-1440.png 1-390.json 1-390.png" "$(cd "$T/out" && echo *)"
check "the password may contain ':' and only goes to staging" 0 0 '{"username":"u","password":"p:w","origin":"https://staging.example.com"}' \
  "$(head -n1 "$T/log" | jq -c .httpCredentials)"
out=$(run clean /ok /missing); rc=$?
check "a page that does not load fails the run, the others are still captured" 1 "$rc" "2 2" \
  "$(grep -c '^ok /ok' <<<"$out") $(grep -c '^FAILED /missing .*404' <<<"$out")"
out=$(run broken /ok); check "a detector that does not run is a failure" 1 $? 2 "$(grep -c 'FAILED .*detector did not run: no browser' <<<"$out")"
run clean >/dev/null; check "no routes -> usage" 1 $?
finish
