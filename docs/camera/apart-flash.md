# pileon-apart-night-2p: why it reads over the flash gate, and two ways to fix it (Camera, 2026-12-18, held)

Status: **held** (the EP, 2026-12-18), ready to pick up after the allowance resets. Nothing is parked.

## The reading

`pileon-apart-night-2p` (two players in a Pile-On who fly apart every 8 s, night) is marked expected-fail in `tools/flash/sources.json`, owner Camera. On f06369b88 in Orb's state, first 600 ticks, primary/half scale:

| | 960x540 | 1024x768 |
| :--- | :--- | :--- |
| Reduce flashing off | 3 / 3.5, FAIL | 3 / 3, over the gate |
| Reduce flashing on | 1.5 / 2, pass | 2 / 2 (area 3), pass |

The readings swing between 1.5 and 4.5 on small changes, so the clip sits near the gate.

## What makes it (the camera's, by the held-camera retake)

- Held-camera retake (`tools/flash/held-camera.mjs`): 1.5 with the camera held at both failing sizes, so Camera owns it. Scenery alone reads 2 to 3 in the failing seconds (ticks 509 to 562).
- A tick-by-tick probe of the scene (`render/tools/two_player_read.gd`'s scene and pads, Reduce flashing off):
  - **The split opens** at ticks 500 to 516. Each half's camera goes from still to 1.6 screen widths a second in 0.05 s, and peaks at 3.0 at tick 510 while zooming out. That's the event at 509 to 512.
  - **Then each half follows its player** at 1.4 to 1.9 widths a second while the two fly apart over the bright hill against the night sky. Those are the events at 547 to 562.
  - The halves' sweep limit (`POC_PANE_SWEEP`, 1.1) should pull a half back until the scenery crosses no faster than that. But the smallest a player may be drawn (`POC_PANE_FAST_R`, 0.048 of the height) stops the pull-back at a zoom of about 0.47.

## What didn't work (one dial at a time, scratch builds)

| Change | Reduce flashing off, 960 / 1024 | Note |
| :--- | :--- | :--- |
| Pane pace 1.6 to 1.0 | 2.5/2.5, 3.5/3.5 | worse: the half falls behind, then catches up |
| Pane pace 0.7 | 4.5/4.5, 3.5/2.5 | worse |
| Sweep limit 1.1 to 0.6 | 2/1.5, 3/2 | better at 960, worse at 1024 |
| The opening's no-lag hold off | 3/2, 3/2 | no change |
| Catch-up haste 2.0 to 1.0 | 3.5/2.5, 2/2 | mixed |
| Panes off | 2.5/2.5, 3/4 | worse at 1024 |
| The camera's reduced-mode limits in normal mode | as main | none of them touch it |
| Smallest size 0.048 to 0.035 (0.028 the same) | 1.5/1.5, 2.5/2.5 | passes, at the gate; but Reduce flashing on at 1024 goes to area 3.5 (a fail), and the player is drawn smaller in a fast flight |
| The layout calm in normal mode (now landed for scatter) | as main | the calm holds 0 or 1 times a match in this scene |

## Two ways to fix it

**(a) A scroll cap for each half (Camera).**
- Limit how fast each half's view may sweep the scenery, in screen widths a second, the way the re-frame limiter already does for the one view (`SCROLL_CAP`, `CAP_LAG`).
- The player may run ahead in his half for a moment, up to a lag bound; past it he's followed at his speed, so he's never lost.
- The opening gets the same cap, eased in rather than starting at full speed.
- Cost: the player drifts toward his half's edge in a fast flight away. That needs a readability row (never off his half, at least the half's box most of the time), the look gate, and the full two-player flash set in both modes.
- About a day.

**(b) Calmer far ground under a moving half (Rendering).**
- Lower the contrast of the far land against the night sky (the bright hill under a moving view), so the same camera move crosses fewer bright-dark edges. Rendering's calm-ground work (`docs/rendering/contrast-plan.md`) is the place.
- Cost: the night look changes; Art's and Orb's taste apply.
- No camera change.

**My lean:** (a) first. It's the camera's own move, it also covers other fast parting fights, and it leaves the look alone. (b) is the backstop if (a) can't hold readability.

## To pick it up

- Scenes: `pileon2apart`, seed 1, planet 7, touch 3, night; the first 600 ticks reproduce the clip's failing seconds.
- Probes: a scratch copy of `render/tools/two_player_read.gd` with `--normal` (Reduce flashing off) and a per-tick dump of each half's aim, speed and zoom (scratch, not committed).
- Reads: `tools/flash/capture-web.mjs --scenario pileon2apart --seed 1 --ticks 600` at both sizes and both modes; the full clip through `run-pixels.mjs` before parking.
