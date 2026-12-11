# pileon-chase: the effects walk every building on the planet six times a second

Performance and Platform, 2026-12-10, for the EP's brief: frame drops on the old PC in single-player Pile-On, flying round the planet with enemies chasing.

**The patch:** `shell-scan.patch` (sha1 a14afcc4), one file of VFX's, `render/vfx/stages.gd`. Drawing only: no sim state, hash, golden or data. Applies to HEAD and to fdc0ed4dc (the build Orb played).

## The cause

To keep burnt-out buildings smoking, `VfxStages.step` looked at **every building on the planet** every 10 ticks, in one tick. The planet Pile-On plays on has about 3,300 buildings. So six times a second one frame paid several milliseconds extra, whether or not anything was burnt.

## The fix

Each tick looks at a tenth of the buildings and notes the gutted ones. The scan tick then does the distance work on those only.

- **The same smoke.** Old and new scans stepped side by side on the same match, with buildings gutted near and far: 48 puffs each, no scan tick differs (`../../tools/pileon-chase/shell_same.gd`).
- The one difference allowed: a building gutted since its tenth was last looked at starts to smoke one scan (1/6 s) later.
- VFX's `effects_check` passes on HEAD without and with the patch.
- **Not run:** the side-by-side against the reference build and the flash modes (ADR 0010). The picture should be the same; the owner takes the gate.

## Before and after

Main PC, 120 s a run, two runs each, all four taken on a quiet machine. Milliseconds a frame, run 1 / run 2. Records: `../../runs/fdc0ed4dc/pileon-chase/summary.txt`.

| | Before | After |
| :--- | ---: | ---: |
| Effects' event reading, 95th | 4.47 / 4.76 | 0.93 / 1.05 |
| Effects' event reading, 99th | 4.95 / 5.39 | 1.07 / 1.18 |
| Effects' event reading, worst | 7.25 / 8.63 | 1.35 / 1.73 |
| The whole frame, 99th | 13.28 / 14.78 | 12.49 / 14.68 |
| The whole frame, worst | 34.69 / 21.49 | 17.80 / 18.73 |
| The whole frame, mean | 9.27 / 9.47 | 9.35 / 10.15 |
| Frames over 16.7 ms | 0.1% / 0.3% | 0.0% / 0.1% |

The six-a-second spike is gone: it was the largest thing in the slowest 1% of frames before (+3.0 and +4.1 ms) and is not after. On this PC it rarely cost a frame, which fits drops showing on the old PC and not here.

**What it means on the old PC (an estimate, not a measurement).** Its processor ran the game's code 2.2 times slower than this one (`../../oldpc-result-2026-11-01.md`). By that factor this scene's steady frame is about 14 to 15 ms of processor time there, and every tenth frame carried about 9 ms more: roughly 23 ms, a missed frame six times a second. With the patch those frames are like the others. The steady frame stays close to the 16.7 ms mark, so drops from other things can remain.

## What else the frame is made of in that scene

After the patch, mean ms a frame on the main PC, run 1:

| Part | Mean | Owner |
| :--- | ---: | :--- |
| Ground streaming (field fill; backs off on a slow PC) | 3.19 | Rendering |
| The rest of the tile ground | 0.84 | Rendering |
| Sim step | 0.92 | Simulation and the director |
| Fighters: pose and animation | 0.85 | Animation, Rendering |
| Split-screen camera, a tick | 0.65 | Camera |
| Planet update | 0.64 | Rendering |
| Effects' event reading | 0.64 | VFX |
| HUD and audio | 0.44 | UI, Audio |

No other single part spikes the way this one did. One-off long frames remain (worst 35 ms in one run, the camera's tick at 21 ms in it); they were not repeatable.

## What was looked for and ruled out

- **The ring swinging:** in Pile-On the horde launches through its own path and never asks for a swing. 0 swings in every run. So no swing warm-up, read-ahead or re-meshing of a turned ring.
- **Network rewind:** single-player, none (EP, 2026-12-10).
- **The sim:** about 1 ms a tick, p99 about 2 ms.
- **The field fill** (streaming the ground ahead) is the largest steady part on a fast PC, about 3 ms a frame. It cuts itself to under 1 ms when frames run late, so on a slow PC it is not the cost. A change that budgeted it by the frame's work showed no gain and was dropped.

## How it was measured

A release program of fdc0ed4dc with the build record's 13 trial switches, the horde and the planet dials (`../../tools/pileon-chase/prepare.mjs`), headless, running the game's own main scene: a Pile-On match as the menu starts one, planet 7, one seat flown by script (`chase_pad.gd`), 120 s, 60 frames a second, with a timer on each part of the frame (`hook-frame.mjs`). **The processor's side only: nothing is drawn, so the graphics card's time is not in it.** Measured on the main PC; the old PC's processor is slower, so each part costs it more.
