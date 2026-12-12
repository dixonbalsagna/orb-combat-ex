# Pile-On timing of Orb's build e3e708949 (2026-12-11)

Question (EP brief): are the frame drops Orb saw "while several enemies chase and the path changes" gone in this build, and does the new rooftop smash add a hitch?

## Method

- Planet 7, first Pile-On match, release export of main e3e708949 with every trial row on (Orb's build as played), run **headless** through `tools/godot-run.sh`, isolated data folder, one program at a time, 120 s (fly) or 180 s (brawl) per run, two repetitions per scene, run order rotated.
- Three variants of the same commit:
  - **A** = Orb's build (roof_send and pack_landing on).
  - **B** = A with `roof_send` and `pack_landing` off.
  - **C** = A with the landed shell-scan (863fe91c8) reversed. The 278-commit-older numbers (fdc0ed4dc) are **not** comparable with this build, so C is the before/after at the same commit.
- Four scenes: `fly-1p` and `fly-2p` (the old chase pad, which flies away from the start town), `brawl-1p` and `brawl-2p` (Netcode's brawler bot, which keeps near the start town and throws heavies, so it produces roof contacts and houses coming down). 2p uses the LAN seat setup.
- Every run was started at load of 45% or less and checked before and after (load 60% or less, fewer than 8 Godot programs). 24 of 24 runs were valid; none were repeated.
- Events are read from state, not the fx list: a roof contact is a body with the roof splash mark whose flight hits rose; a house down is a rise of `structuresLost`.
- Tools: `docs/perf/tools/pileon-chase/` (`prepare.mjs --all-rows --off ... --unpatch`, `run-scenes.mjs`, `scenes.mjs`, `chase_frame.gd`, `chase_pad.gd`, `hook-frame.mjs`).

## Caveats

- **CPU side only.** A headless run does not draw; the graphics card's share cannot be measured here (no-windows rule). Frame times are the game's own work per frame.
- ADR 0013: there is no minimum spec yet. Nothing here says anything about any other machine.
- **The ring never tilted** in any scene (swing 0.0% of frames in all 24 runs), so "chase while the ring tilts" is empty. The closest scene is the fly chase (the path changes) and the brawl (the pack and fighters move about the start).
- The brawl scenes are bot-driven, so A, B and C do not play out the same fight; roof windows exist only in A and C (B has no roof sends by design). Differences between A and B are the change of the fight as well as the cost.
- Four isolated one-frame stalls (99 to 1246 ms of wall time, own work 0.02 to 0.10 ms, no tick run) show in the 1p brawl runs of A and C near tick 6000 to 6070, and none in B. They are not game work (own process time is a few tenths of a millisecond) and not a roof event; I could not tell their cause. They set the "worst" of those runs and nothing else (p99 is unmoved).

## Results (ms per frame; headless, CPU side)

| scene | variant | median | p95 | p99 | worst | over 16.7 ms |
|---|---|---|---|---|---|---|
| fly-1p | A / B / C | 9.86 / 9.89 / 9.67 | 10.81 / 10.78 / 10.54 | 11.19 / 11.15 / 11.11 | 22.8 / 20.8 / 23.6 | 0.01 / 0.02 / 0.01 % |
| fly-2p | A / B / C | 12.26 / 12.20 / 12.10 | 13.44 / 13.40 / 13.95 | 14.36 / 14.32 / 16.35 | 22.8 / 29.0 / 45.9 | 0.16 / 0.11 / 0.76 % |
| brawl-1p | A / B / C | 9.18 / 9.66 / 9.45 | 17.55 / 15.40 / 18.14 | 23.43 / 19.16 / 23.39 | 358.8* / 33.8 / 1245.7* | 6.1 / 2.6 / 6.8 % |
| brawl-2p | A / B / C | 20.16 / 16.26 / 20.07 | 36.47 / 43.10 / 36.24 | 42.36 / 49.68 / 42.28 | 86.0 / 73.3 / 64.9 | 66 / 48 / 66 % |

\* the stall frames above. "Busy wave" (top quarter of bodies alive) rows are in `scene-summary.txt` and sit within 1 ms of the all-frame numbers.

30 frames from an event (A, then C; B has no roof contacts):

| scene | window | median | p95 | p99 | worst |
|---|---|---|---|---|---|
| brawl-1p | roof contact (14 events) | 10.94 | 21.09 | 25.20 | 37.2 |
| brawl-1p | house down (14) | 13.04 | 23.34 | 36.20 | 38.4 |
| brawl-2p | roof contact (28) | 19.03 | 39.97 | 43.83 | 51.1 |
| brawl-2p | house down (40) | 25.86 | 39.99 | 44.07 | 52.9 |
| brawl-1p, roofs off (B) | house down (18) | 11.87 | 17.86 | 24.81 | 28.9 |
| brawl-2p, roofs off (B) | house down (8) | 29.13 | 48.06 | 55.64 | 67.2 |

## What the numbers say

1. **The chase itself is fine in one player**: fly-1p median 9.9, p99 11.2, 0.01% of frames over 16.7 ms. Two players fly-2p: p99 14.4, 0.16% over. The drops are not in the plain chase of this build.
2. **Shell-scan is real but small at this commit**: fly-2p p99 16.35 (C) to 14.36 (A) and worst 45.9 to 22.8; fly-1p and the brawls show no difference. VFX events cost 0.49 to 0.55 ms a frame either way.
3. **The new roof smash adds cost around the contact**, in one player: frame time rises to a roof window median 10.9, p95 21.1, worst 37.2 (against 9.2 / 17.6 / 23.4 for all frames of the scene); the window's mean render-view time is 8.0 ms against 6.5, of which the **ground field fill (`g_fill`)** is 3.1 against 1.8 and sim 1.16 against 1.00. With roof_send and pack_landing off (B) the one-player brawl tail is lower (p95 15.4, p99 19.2, 2.6% over 16.7 ms against 6.1%). I cannot split that into "cost of the roof code" and "cost of a busier fight" with these runs.
4. **The brawl drops are the ground profile re-read, with or without the roof.** In the brawl scenes every slow frame carries a `g_profile` re-read (`_profile` in `render/core/tile_ground.gd`): 93% of slow frames in 1p, 99 to 100% in 2p. In 2p it runs on 83% of frames at about 10 ms each (mean 8.35 ms a frame; the render view as a whole 17.2 ms); in 1p on 20% of frames at about 4.5 ms; in the plain chase it showed on 0.0% of frames above my 1 ms threshold, but that is a cost threshold, not a count: Rendering counted it re-reading on 81 to 89% of chase frames, at almost no cost because there were no marks to read (correction, 2026-12-12). It is the same in A, B and C, so it belongs to neither roof_send, pack_landing nor shell-scan.

## Over my budget lines (docs/perf/budgets.md)

| spike | system | owner | one proposed fix |
|---|---|---|---|
| ground profile re-read, 8.4 ms mean a frame in 2p brawl (10 ms when it runs, on 83% of frames), 0.9 ms in 1p | `RenderTileGround._profile`, fired by the `due` test in `render/core/tile_ground.gd` (lines 240 to 252) | Rendering | Find which `due` term fires every frame in a brawl (a field version or `storeN` bump from terrain damage, or the heading test `dot < 0.9999999`), then re-read only the changed columns, or slice the re-read across frames the way `_fill_slice` slices the fill. I have not instrumented which term fires; Rendering should. |
| ground field fill, +1.3 ms in a 30-frame roof window | `RenderTileField.fill` via `_fill_slice` | Rendering (World owns the damage that dirties it) | It already slices by frame time; lower `TILE_FILL_MAX_US` while a burst of terrain edits is in flight, so a roof contact does not take the room. |
| sim step 7 to 12 ms on single frames inside roof windows (worst roof frame 37 ms: sim 7.4, VFX 5.7, view 21) | roof send and house fall in sim and VFX | Simulation (sim), VFX (events) | Hold; one-off frames, no fix proposed until the profile above is dealt with, since the view is the larger share. |

The fly scenes are over the p95 budget line of 8.3 ms and sit near the p99 line of 12 ms (fly-1p p95 10.8, p99 11.2); the budget line is for full effects on the reference target and this run is the CPU side only, so I do not read that as a failure and make no claim past this machine.

## Files

- `scene-summary.txt` full output of `scenes.mjs` (every, ring swinging, busy wave, roof and house windows, parts).
- `runs.txt` the validity log of all 24 runs.
- The raw per-frame records (24 files, 19 columns, microseconds, 5.8 MB gzipped) are kept outside the repo, in Performance's scratch folder. `scenes.mjs` reads the full CSVs that `run-scenes.mjs` writes, so a re-run reproduces them.

## Correction, 2026-12-12: these runs used a 64 by 64 screen

The headless display is 64 by 64 unless a size is set, and these runs used it. The numbers stay as measured. Ground and drawing work differ at 1280 by 720 (see the correction in `docs/perf/runs/c404cde05/re-time/`), so the view-side times and the shares over 16.7 ms here are not what a player at a normal size gets. Findings read from the code, and the sim's own times, do not turn on the screen. The four isolated single-frame stalls: see `docs/perf/runs/7f6ee8df1/stall/`.
