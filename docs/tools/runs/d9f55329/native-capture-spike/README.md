# Park: native capture spike (a), a clip window played under a virtual display and read (ADR 0016)

Tools, 2026-12-21. EP brief (run it on GitHub runners, not Orb's PC). Patch `native-capture-spike.patch` (sha1 61b7a637), applies clean to 3544f66e3 with `git -c core.autocrlf=false apply --whitespace=nowarn`. Frozen once reported.

## What it is

- `tools/flash/flash_worst.gd` (Tools' own, the headless count's player) gets `--capture=<dir>` (one PNG a tick from its 960x540 viewport after the tick has drawn), `--size=WxH`, `--skip=N` (a window), `--modes=normal|reduced`. A headless run with `--capture` refuses at once (exit 2): it would draw nothing. Without `--capture` nothing changes (the plain run was checked: exit 0; `flash/selftest.js` 105 checks ok).
- `tools/flash/native-read.mjs`: reads such a folder with the same analyser at full scale and the default scale, takes the worst, and prints the nightly's recorded value for the clip beside it (`nightly-baseline.json`). Counts for no gate.
- `.github/workflows/native-capture-spike.yml`, by hand only: Xvfb + Mesa GL on a free runner, plays the window with the editor binary (`--rendering-driver opengl3`), reads it, prints seconds a tick against the web nightly's 8 to 21, and keeps NUMBERS ONLY (no frame, still or clip: they show fighters; Legal RL-348's rule for captures). Inputs: scenario (clash), mode (normal), ticks (240), skip (0), renderer.
- `renderer: forward_plus` runs the same scene on Mesa's software Vulkan (lavapipe): the Forward+ cost probe of today's look.

## What it will and will not tell

It answers speed and agreement of the readings (primary, red, area 15%, two-second) for one window. It does not compare pictures pixel by pixel with the web frames, and it differs from the web hook in one known way: `main.frame(DT)` draws at the game's own interpolation point, where the web hook draws at the end of the tick (0.9999). If the numbers disagree, that is the first thing to look at. Needs a landed workflow file on main before `gh workflow run native-capture-spike.yml` can start it (a workflow runs only from a pushed ref).

Checks (scratch clone): the plain headless run exits 0; the headless `--capture` refuses with exit 2; `native-read.mjs` ran on a made clip; `check-workflows` ok (24 files); content screen 0 failing. **The first real run on a runner is the test of the capture itself**: I could not run a window here (no Godot windows on this PC).
