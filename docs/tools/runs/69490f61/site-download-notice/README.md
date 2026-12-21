# Park: the public page becomes the desktop-download notice, and no playable /play/ can come back (ADR 0016)

Tools, 2026-12-21. EP brief (Orb's order, ADR 0016). Patch: `site-download-notice.patch` (sha1 f4532d08), applies clean to fc17ff094 with `git -c core.autocrlf=false apply --whitespace=nowarn`. Frozen once reported.

## What it does

1. **The words** (`tools/site-notice-offline.json`, the page at /, /play/, /bench/, /band/ and 404): the heading "The playable build is offline for now." and the flash paragraph become "The game will be a desktop download." and "Orb Combat EX is being made as a desktop game for Windows, Linux and macOS. It will not be a browser game, and there is nothing to play on this page. When there is a release, the download link will be here. There is no date for it." Everything else stays, including the AI-made disclosure, the "features may change" line, the no-personal-data line and the issues contact route (content screen still requires it). **These are DRAFT words: Legal's row decides them, and whether the RL-171 flash finding stays on a page that carries no game (the draft drops it).** The file's `_why` says so.
2. **No playable site, for good.** `build-site.mjs` exits 1 on GitHub Actions for any config that is not `"offline": true` (even with `--local`). `check-site-offline.mjs` now FAILS on an online `site.json` (it used to print "nothing to check" and pass). The CI `site` job runs `site-offline.mjs --check` first, so a commit that flips `site.json` is red and `deploy` (which needs `site`) never runs.
3. **The CI `site` job is slimmed** to: checkout, node, `site-offline.mjs --check`, `site-takedown.mjs` (the notice, the same page `takedown.yml` publishes), `check-site-offline.mjs`, the Pages artifact. Gone from it: the Web export, the band prototype export, the pin steps, the template check, the interim check and the public-build hook check. Same job id (`site`), so `deploy`'s `needs` and `check-workflows.mjs` are unchanged; the job's title is now "Build the public page (the desktop-download notice, no game)". Budget row note updated (about 1.0 min before, under 1 expected).
4. **The kill switch's words** (`site-offline.mjs`) check the new words instead of RL-171's three phrases; the self-test's row says the same, plus two new rows (Actions refusal; offline check fails online). `site-interim-selftest.mjs`: 257 checks ok.
5. `docs/tools/site-interim.md` gets a "retired" banner. `tools/site.json`'s `_why` says ADR 0016.

## Not changed on purpose (dead but entangled; cleanup is a later park)

The interim and pin code (`site-interim*.mjs`, `check-site-interim.mjs`, `site-pin*.mjs`, `site-template*.mjs`, `check-site-hook*.mjs`, the interim half of `build-site.mjs`) stay and their self-tests still run. They are not simpler to delete now: `site-interim-owner.json` is the README words of `desktop-builds.yml`, `release-pass.mjs` and `tools/flash/*` are the flash pass's, and `player-watch.mjs` reads `site.json`. Listed in `docs/tools/browser-retirement-plan.md` for a careful cut.

## Checks run (in a scratch clone)

`site-interim-selftest` 257 ok, `check-workflows` ok, `ci-budgets-check` ok, `content-screen` 0 failing, the notice built and passes `check-site-offline`.

## Needs

- **Legal**: a row on the new words (and whether the flash finding line stays). The in-game flash notice and the friend README are untouched.
- **EP**: lands with Legal's row. Also outside my paths: `README.md` line 7 still says the hosted build "is offline for now", and `docs/legal/page-fixed-lines.md` still lists RL-171's three phrases as this page's fixed words: Legal's file, to amend with the row.
- Orb's call on the live /play/ page is not needed for this park: it is already the notice; this only changes the words and locks it.
