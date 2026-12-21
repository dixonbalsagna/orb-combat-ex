# Park: what Legal's RL-469 needs beyond the window launcher ((a), (b), (f), and (c), (d) in the reading tool)

Tools, 2026-12-21. EP brief. Frozen once reported. Two patches, apply together to 9c97bf4eb with `git -c core.autocrlf=false apply --whitespace=nowarn`:

- `window-proof-rl469.patch` (sha1 18708e24): Tools' files.
- `grant-main-flashcap-bypass.patch` (sha1 eef01bcb): **a grant on `render/core/main.gd` (Rendering's), one line**: the `flashcap` word's notice skip now also asks `UiHud.bypass_allowed()`.

## A finding the route scan made, for Legal to see

Writing the route scan for (b) found two ways a build players get could skip the first-start flashing notice, both reachable by an argument:
1. `render/core/main.gd:147`: `if args.has("flashcap") and not manual: UiHud.notice_auto = false`. In a locked desktop build, `-- --flashcap` on the command line skipped the notice (the six bypass words are refused by `bypass_allowed()` in the HUD, but this line did not ask it). The grant makes it `... and UiHud.bypass_allowed()`; a locked build answers no.
2. `ui/demo/hud_demo.gd:33`: `UiHud.notice_auto = args.has("notice")`, a demo scene that was packed (nothing references it; a scene named on the command line starts it). `ui/demo/*` is now excluded from all four presets.

## What it does, per RL-469 condition

| | |
| :-- | :-- |
| (a) | The guard saves the lines it printed in the proof file (`printed`) with verdict, record and `noReading`; a run ended because the machine got busy exits 78. `tools/flash/native-read.mjs` takes `--proof` and VOIDS (exit 2, frames left alone) a reading with no proof, a proof that did not hold, a run that did not finish (busy card, full-screen program, time limit, non-zero exit) or a proof of another capture folder. `--unproven` (the runner spike's reading, `native-capture-spike.yml`) asks none and records `countsForG4: false`. |
| (b) | `routeProblems` 4b: every packed write of `notice_auto` must sit in a branch asking `bypass_allowed()`. `NEVER_PACKED` gains `tools` and `ui/demo`: every preset must exclude them and the built pack's file list is read for them (so the capture path, `tools/flash/flash_worst.gd`, and the demo are provably out). Self-test rows: the real tree passes; the ungated line, a new ungated write, a preset packing tools/ or ui/demo/ are named; a comment or a comparison is not a write (desktop-package-selftest 277 checks). |
| (c) | `native-read.mjs` deletes the PNGs after the analyser; the record says `framesDeleted`; only numbers and the proof are kept; `--keep-frames` keeps them and the reading counts for nothing. |
| (d) | A capture run needs `--tier low\|high`; the proof's `record` holds the tier, the renderer the run asked for and the adapter the program's log named (e.g. "NVIDIA - NVIDIA GeForce RTX 5070 Ti"); the reading tool voids a proof missing any. |
| (e) | unchanged (the lock; Windows only). |
| (f) | The probe stops the run at once on a window of the program on the visible desktop (`visible-window`) or the program becoming the foreground window (`took-focus`), and does not start if the foreground-change event cannot be hooked (`cannot-prove-focus`); the proof says "STOPPED: the guard could not prove the window stays off every screen" and the run is no reading. |

New self-test: `native-read-selftest.mjs` (21 checks, a CI step in flash-selftests). Window guard self-test 47 checks.

## Checks (clean clone of main plus both patches)

`desktop-package-selftest` 277, `native-read-selftest` 21, `window-guard --self-test` 47 (the whole guard end to end with a stand-in engine), `flash/selftest` 105, `site-interim` 257, `site-template` 113, `site-pin` 34, `head-export` 11, `export-guard` 22, `desktop-local-build` 68, `check-desktop-audience` 13 and its check, `run-pixels` pass, `godot-run-guard` 22, `check-workflows` ok, `ci-budgets` ok, `check-scripts` 0 unreviewed, content screen 0 failing. `release-pass-selftest` reads the committed HEAD ("this repository at HEAD, locked"): it fails in a tree where the patches are applied but not committed (it names the two findings above), and passes (162) once they are committed, so **land both patches in one commit**.

## Not done here

The hidden-window proof itself is unchanged and accepted. No new window run was needed for this park (the new stop rules need a program that shows a window on the visible desktop to exercise, which I will not make; they are exercised by the self-test's rules and by the guard's end-to-end run staying clean).
