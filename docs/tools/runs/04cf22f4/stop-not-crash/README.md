# stop-not-crash: 127 is not a crash, and a leading `--` is refused (Tools, 2026-12-22)

Patch: `stop-not-crash.patch` (sha1 0b9c78d6). Applies on ea019e446. `tools/godot-run.sh`, `tools/machine/turnstile.mjs`, two self-tests, `docs/tools/godot-launcher.md`.

## The "crashes" were stops

PowerShell's `Stop-Process` ends a process with -1, and Git Bash reads that as 127, the code the launcher called a crash. All 13 entries in the crash log follow a session's own `Stop-Process` by 1 to 2 s (12 Encounter, 1 Rendering). Tried with a stand-in: `Stop-Process` gives 127, `taskkill /F` 1, a bash kill 143.

**So 127 as the explanation of Simulation's odd result falls too: its cause is open again.** The alert box on Orb's screen (an address inside KERNELBASE) was a real fault and is still unexplained.

## The leading `--`

World's import `godot-run.sh --class short --time-limit 450 -- --headless --path . --editor --quit` sent the engine's arguments to the game, which ran until the time limit. It is now refused (exit 2) before anything runs.

## Checked

Launcher guard self-test 50 of 50, turnstile self-test 48 of 48. No engine run.
