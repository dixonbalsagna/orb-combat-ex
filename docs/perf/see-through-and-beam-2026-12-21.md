# See-through, and a stage-6 beam in a city Pile-On (Performance and Platform, 2026-12-21)

Both read in a quiet window overnight on this PC (Ryzen 7 9800X3D, RTX 5070 Ti), 1280x720. Valid runs only: no Godot process seen before, during or after, and the load rule held. Raw files: `runs/790c2477d/see-through/` and `runs/f39a51b23/beam/`.

## 1. See-through: no measurable cost

Web build of main 790c2477d with my scratch hook, scene `mashcity`, seed 12345, 600 ticks after a warm-up, two runs each, main and park alternating. The two exports differ in one data row: `data/render/see-through.json` `enabled` false (as main ships it) and true.

| Mean of two runs | Row off | Row on | Difference |
|---|---|---|---|
| Still: frame mean, ms | 19.2 | 18.4 | -0.8 (inside run noise) |
| Still: view update mean, ms | 12.0 | 11.7 | -0.3 |
| Turning (course turns 60 degrees at tick 150): frame mean | 17.8 | 17.9 | +0.1 |
| Turning: view update mean | 11.3 | 11.5 | +0.2 |
| Draw calls, primitives | 224, 306,220 | 224, 306,220 | none |

- **Answer: 0 to +0.4 ms in the view update, which is the one line-of-sight test a frame; not resolvable from the run-to-run spread (the first run of each pair read 1 to 4 ms slow in both builds).**
- Draw calls and primitives are identical, so in this staged scene no building was brought down: **the cost of the test is measured, the cost of an active see-through (a building fading or lowering in the shader) is not.** A scene with a building between the lens and a fighter would be needed.
- Browser, graphics card and processor on one machine; the integrated GPU and the laptop class were not read.

## Side finding: the city frame is far above October's

On today's main the mashcity frame is **17.6 to 21.1 ms at the median (p95 33)**, of which the game's **view update is 11 ms** (tick 0.6, effects 1.9). The October audit read **6.5 to 7.3 ms at the median (p95 9.8 to 11.5) and a view update of 1.9 ms** in the same scene name. The scene has since been re-laid (a city set down beside its tallest tower) and the ground is the tile ground, so this is not a like-for-like regression, but it is the biggest number in the city frame. The native headless runs agree (a city frame of 12 to 14 ms; the ground's tile work about 3.4 ms of the view). Not investigated further.

## 2. A stage-6 beam in a city Pile-On, juggle off and on

Native, headless (processor time only; the graphics card is not in these numbers), main f39a51b23 in Orb's state with np-c-beams and a hook that fires a stage-6 beam from the first seat every 240 ticks, at the game's own crowd in wave 7 to 8 (a pack of 2 to 7 within 1,500 units at each shot, 0 to 5 bodies touched). Two seats twice, one seat once. A = juggle off, B = juggle on (4 flight slots a seat). All six runs valid.

| Wall ms a frame | 2 seats A (2 runs) | 2 seats B (2 runs) | 1 seat A | 1 seat B |
|---|---|---|---|---|
| No beam: median (p95) | 14.7, 14.9 (27.3, 27.6) | 17.3, 15.7 (31.6, 32.5) | 14.0 (19.1) | 13.7 (21.8) |
| Beam live: median (p95) | 15.8, 15.9 (31.8, 34.0) | 18.6, 16.3 (48.2, 28.9) | 15.0 (23.9) | 14.7 (26.3) |
| Frames over 16.7, beam live against none | 39, 41% against 21, 27% | 66, 44% against 58, 34% | 27% against 17% | 20% against 15% |
| The fire frame: median (p95) | 18.2 (62), 20.3 (41) | 27.4 (50), 17.7 (38) | 18.5 (36) | 20.6 (40) |

- **A beam on screen costs about +1 ms a frame at the median and +4 to 5 ms at the p95** (1 seat: +1.0, p95 +4.8; 2 seats: +1.0 to 1.1, p95 +4 to 6), and the share of frames over 16.7 ms rises by 10 to 18 points.
- **The fire frame costs +3.5 to +5.5 ms over a quiet frame at the median** (about +4 ms of it is the sim, +0.9 draining, +0.7 effects), p95 36 to 62 ms. That is one frame every beam, in the sim, not in the drawing.
- **Worst frame after a shot** reached 100 to 206 ms in some runs, but the no-beam frames reach 100 to 206 ms as well, so those are not the beam's.
- **Juggle on against off, same crowd:** sim tick per tick (quiet frames) 1.78 and 2.08 ms against 2.41 and 2.10 (2 seats), 1.65 against 1.70 (1 seat). Quiet frame median: 2 seats +0.8 and +2.6 ms (the +2.6 pair had Godot jobs of others start in its closing minute, so I trust +0.8), 1 seat -0.3. **The juggle's slots cost between nothing and about 1 ms of the frame here, 0 to 0.3 ms of the tick; the runs cannot separate it from noise.** (Encounter's +26 to 29% on the tick is on top of the 1.7 to 2.1 ms tick: about 0.5 ms.)
- **Not measured:** the beam's graphics cost (the wider beam was +3.8 ms on the stage-6 flight frame on the web Radeon in December, `beam-width-2026-12-01.md`), a bigger crowd (Orb: measure the game's own crowd), the laptop class (about x2.4: a fire frame is then about +10 ms and its p95 about 90 to 150 ms).

## Tools made on the way

- `tools/flashcap-probe.mjs` prints the capture hook's state every 2 s.
- **Why mashcity "never ticked" for Rendering and me:** the match takes about 8 seconds to build, and on a fast graphics card frame-bench's warm-up frames (720) were gone in about 2 seconds, before the match existed. The fix is `--warm-tick 100` (`see-through-pairs.mjs` passes it). The scratch hook (`make-audit-sites.mjs`) is also needed for the numbers: Rendering's exports had none.
- `make-audit-sites.mjs` has two variants, `stoff` and `ston`, built from one commit with the row off and on (`scratch-hooks/see-through-on.patch`).
