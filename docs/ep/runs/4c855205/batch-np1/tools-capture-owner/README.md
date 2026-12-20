# capture-owner: a capture without a session name is refused

Tools, 2026-12-06 (EP brief, after a capture ran for over an hour as `nosession/flash`). **Not committed; frozen until the EP confirms landing.**

## What

`capture-owner.patch` (sha1 a63fe3f81ea0, 0 CR, applies on HEAD 6e88d660's tools; five files, all Tools'):

- `tools/machine/browser.mjs`: a new exported `sessionName(o, env)`. The name is the `session` option, else `MERIDIAN_SESSION`, as a slug; on a GitHub runner (`GITHUB_ACTIONS=true`) with neither it is `ci`; anything else **throws** with a message that says what to pass. `launchBrowser()` calls it first, before it looks for a browser, makes a profile folder or starts the helper. The old fallback to `nosession` is gone. Every capture goes through this one function (`capture-web.mjs`, `capture.mjs`, and what run-pixels and the clip kits start), so no path escapes.
- `tools/flash/capture-web.mjs`: refuses at the top (`REFUSED`, exit 2), before it serves the page, so a long run does not discover it at the first clip.
- `tools/machine/selftest.mjs`: three new no-browser checks (in `--quote-only`): the refusal and its message; the order option, then `MERIDIAN_SESSION`, then `ci` on a runner; and that `launchBrowser` with no name throws before a profile folder exists.
- `tools/flash/pixel-selftest.mjs`: its captures now pass `--session selftest` (they passed no name; they would have been refused off a runner).
- `docs/tools/machine-captures.md`: one sentence.

## The runner

The nightly, the pixels dry run and the web-parity job start captures on GitHub runners; none of the flash workflows sets `MERIDIAN_SESSION` (only web-parity does, `ci-web-parity`). The `GITHUB_ACTIONS` fallback to `ci` keeps them working with no workflow change. It was tried by running capture-web with `GITHUB_ACTIONS=true` and no name: it captures.

## Checked (scratch tree of HEAD with the patch)

- `tools/machine/selftest.mjs --quote-only` with the session variables unset: all pass, including the three new checks.
- `capture-web.mjs` with no name: REFUSED, nothing written; `machine/capture.mjs` with no name: FAILED with the same message, nothing started. With `MERIDIAN_SESSION` set: a 3-frame mock capture works.
- `tools/flash/pixel-selftest.mjs` (six scenes through headless Chrome) with no `MERIDIAN_SESSION`: ok. `run-pixels-selftest.mjs` passes, `selftest.js` 80 checks.
- Content screen and record-paths on the docs.

## What this changes for others

Any script that starts a capture with no name now stops with the message, wherever it runs off a runner. The only one found with no name at all is `tools/bench-web.mjs` (Performance's): it needs `MERIDIAN_SESSION` set, as the machine rules already ask. `tools/clips/make.mjs` and several preview scripts fall back to `tools-pipeline` when the variable is unset, a name that points at Tools instead of the real owner (a separate cleanup; not changed here).

The one-line fix for a refused run: set `MERIDIAN_SESSION` to your own session title, or pass `--session`.

## Re-checked 2026-12-19 on 92a93c18f

**Re-cut; this replaces the patch and the sha1 above.** Added: `run-pixels.mjs`, `held-camera.mjs`, `match-flash-read.mjs` and `bench-web.mjs` take `--session` and pass it to the captures they start (without it, the refusal would have stopped all four on this PC unless `MERIDIAN_SESSION` was set, and their `--session` was ignored or refused). Passes: the machine self-test `--quote-only`, run-pixels, held-camera, match-flash-read and export-guard self-tests, and the data job. No browser was opened. Once it lands, a session script that starts a capture must pass a name.
