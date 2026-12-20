# Step 1: the friend's Windows program reading, the probe (park)

Tools, 2026-12-20. For the EP, after Legal's RL-449. One patch (`friend-read-windows.patch`, sha1 1965fd95, cut on 735019ab7, applies on main now). Tools' paths only, plus one CI step line. Frozen until you commit it. **Built and self-tested; never run**, because it needs a GitHub-hosted Windows runner and no session opens a game window on Orb's PC.

## What lands

| File | What |
| :--- | :--- |
| `.github/workflows/friend-read-windows.yml` | by-hand workflow, one job on `windows-2025` (see `docs/tools/friend-read-windows.md`) |
| `tools/first-run/runner-program-read.ps1` | starts the program, presses past the warning with ordinary keys from a table of eleven, plays the fixed key pattern, writes frames; refuses off a hosted runner |
| `tools/first-run/friend-program-read.mjs` | numbers only: the pack's file-list hash and content hash; the picture check and the warning evidence |
| `tools/first-run/friend-program-read-selftest.mjs` | 29 checks holding RL-449's five conditions on the workflow and the script as text, plus the pack and number functions; ten mutations I tried (self-hosted, tmate, uploading the frames folder, a longer keeping time, a delete that is not `always()`, no hosted proof, a push trigger, an extra key, stop by name, no script guard) were each caught |
| `tools/desktop-package.mjs` | `packListHash`: file-list hash and content hash of a program's pack |
| `tools/desktop-local-build.mjs` | the friend build's record now prints the same two hash lines per program (RL-449 (5)) |
| `tools/clips/desktop-record.mjs` | two options: `--screen` (names the runner's desktop in the record) and `--size-arg` (the size was asked by the program's own argument, no settings file); the defaults are the Linux kit's, unchanged |
| `.github/workflows/ci.yml` | one step in the data job: the new self-test (name quoted, as ci.yml needs) |
| docs | `docs/tools/friend-read-windows.md`; a line in `friend-part2-plan.md` |

## Checked (clean clone at 735019ab7 plus the patch)

Data job 44/44 (was 43). `check-workflows` ok (22 files), `check-workflow-shell` ok, `check-workflow-paths` ok, `check-scripts-table` ok (0 unreviewed). Self-tests: friend-program-read 29, desktop-record 24, desktop-package 266, desktop-local-build 66. The PowerShell script parses (0 errors). Content screen 0.

## To run it (after you commit and push)

Actions, **Friend read, Windows program (numbers only)**, Run workflow, defaults (600 frames, 1280x720, no expected hash): **a probe**. I can dispatch it and read it with `gh` if you say so. It reports: whether the window opens, whether the keys reach the game, whether the warning is drawn before the press, the frames written a second under software Direct3D, the analyser's numbers, and the minutes used. A public repository's standard runners cost nothing.

## Not done, not known

- **The key script has never met a window.** Its first run is the test, and a failure will say where (a step line with frame and second, the program's own text lines, the recorded size). Expect one or two rounds of fixes.
- **The renderer on a hosted Windows runner is a guess from `windows-local`** (ANGLE over WARP drew a still there). Whether the movie writer records under it and how fast is unknown.
- **The picture check is the measured values only.** `linux-picture-check.md`'s replay comparison against the browser build is still a design; until it exists, or Legal accepts the values, this does not count as the G21 reading.
- No G21 reading can run until the friend's list is frozen and the build record carries a file-list hash line (it does now, in this patch): the hash to give `expect_pack_hash` comes from a friend build made on Orb's PC after this lands.
