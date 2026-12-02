# match-flash-read: a flash reading of one window of a saved match

Owner: Tools. Parked 2026-12-01. Patch: `match-flash-read.patch` (apply from the repo root with `git apply`; independent of `linux-reading-names`). How to use: `docs/tools/match-flash-read.md` in the patch.

## What changes

- New: `tools/flash/match-flash-read.mjs` (the driver), `record-hook.mjs` (puts a playback into the capture hook of a scratch copy; Rendering's file is not changed), `record_check.gd` (headless: replays to the end, gives the state at a tick), `match-flash-read-selftest.mjs` (a CI line).
- `capture-web.mjs`: `--record` and `--check-tick`; `clip.json` gains the page's state hash.
- `tools/check-scripts.json`: a reason for `tools/flash/record_check.gd` (run by match-flash-read.mjs against a saved match, so not a CI line; the driver's self-test is the CI line); `docs/tools/check-scripts.md` regenerated with `--write`. The gate's scripts-table check failed on it in s469 (55 unreviewed, ratchet 54); now 54 of 54.

## Checked

- Self-test 10 checks; the launch lint holds.
- On the saved match of run 46648525387, commit 3c783a0f: the tree built with the playback (no script errors), **the Linux-recorded match replays here to its final state**, state at tick 8640 `6fa1d614d090dd73`.

## Proven in a capture slot (2026-12-02)

- The web page's state at tick 8640 equals the headless replay's, at both sizes: it is the match that was played.
- Stretch 5, base: 4 / 4 / 4 at 960x540, 3.5 / 4 / 3.5 at 1024x768, red 0 (primary / area / two-second). About 12 minutes, 2 frames a second.
- Camera has used it with a lever patch and reproduced the base.

## Added after Camera's first use

- `--repo <the project's folder>`: a copy of the tool outside the project says so in plain words instead of failing at "git archive". A wrong folder or a missing commit fails at once.
- It lowers its own priority, so it needs no `Start-Process` or `bash -c` wrapper (which dropped the arguments).
- Self-test: 14 checks.

## Re-cut 2026-12-01 on main 70f38921 (after linux-reading-names landed)

- `git apply --check` clean; with it applied: `node tools/check-scripts-table.mjs --check` 326 scripts, 54 unreviewed (ratchet 54); self-test 14 checks ok; `node tools/validate.js` 340 files, 0 errors.

## Not proven

- Nothing here says what a person's graphics card or the desktop package would draw.
