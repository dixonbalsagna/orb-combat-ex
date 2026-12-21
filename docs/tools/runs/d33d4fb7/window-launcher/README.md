# Park: the guarded window launcher (Orb's decision of 2026-12-21; capture and native frame benches only)

Tools, 2026-12-21. EP brief. Patch `window-launcher.patch` (sha1 682d6bcb), applies clean to d33d4fb7e with `git -c core.autocrlf=false apply --whitespace=nowarn`. Frozen once reported. Docs: `docs/tools/window-launcher.md` (in the patch), which also holds the proof run.

## What it adds

- `tools/machine/window-guard.mjs` (+ `window-probe.ps1`, `window-allow.json`, `window-guard-selftest.mjs`): the one way a session opens a Godot window. Machine-wide lock (one window at a time), idle check (the card, and nothing full screen in front), a **hidden desktop** (nothing drawn to any screen, no focus, no input; also `--position` off-screen), below-normal priority, a job object that ends the tree, a time limit, a stop when Orb starts something, a proof file. Allowlist: only `tools/flash/flash_worst.gd` with `--capture`, and a built program with `--bench` or `--write-movie`.
- `tools/godot-run.sh --window`: refused unless the guard's lock nonce is in the environment and in the lock's owner file, and `ORB_RUN_DATA` is set; no `--headless`, `--position -32000,-32000` added. Plain runs are unchanged (the existing launcher self-test, 22 checks, passes).
- `flash_worst.gd --capture` (the spike's tool) made to work in a window: no first-start notice card (as the web capture hook does), the focus-lost pause closed (a hidden-desktop window never has focus), and waiting out the match start a frame at a time. **This is also why spike (a)'s first runner run (50878511283) took pictures of nothing: 0 pictures, 0 ticks; the same notice card paused the match on the runner.** The headless count is unchanged.
- A CI step for the self-test (flash-selftests): 38 checks, the hidden-desktop part runs on Windows only; Linux runs the lock, allowlist, idle, proof rules and the launcher's `--window`.

## The proof (docs/tools/window-launcher.md, last section)

A 300-tick clash window, on Orb's PC off a scratch clone: foreground changes **0** (OS event hook over the whole run), 0 windows of the program on the visible desktop, its window seen on the hidden desktop, BelowNormal, card 10.7% at the start and 12.6% at most from other programs, 300 pictures in 50.4 s in all, exit 0. The foreground window before and after was Orb's Claude window. I could not look at the screen, so the proof is the OS's own records, not an eye.

Honest limits: `--position -32000` is passed but the window came up at the monitor's rectangle on the hidden desktop (nothing is drawn there either way); the stop on a busy card samples every 3 s; a Windows machine only for now.

## Needs

- **Legal**: the capture path starts without the flashing-warning notice card (same as the web hook's `--flashcap`), in a window nobody can see, to produce pictures for the analyser. Please say if that needs a row.
- **EP**: land it, then the spike's `flash_worst.gd --capture` fix goes to the runners with it (re-dispatch spike (a) afterwards). Until you accept the proof, no director opens a window.
