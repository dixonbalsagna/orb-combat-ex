# Quiet window on 77c7f294e: latency, beam detail, horde, loading, frames

Performance and Platform, 2026-12-07, for the EP (A-CONTROLS-08, A-PERF-04, A-PERF-06, Beam detail, horde reading 12). Orb's PC (the development machine, with its processor's built-in graphics). Every reading below was taken with no capture browser, at most 6 Godot processes and load under 30%. Builds are scratch exports of 77c7f294e. Records: `runs/77c7f294e/`.

## Press to picture (A-CONTROLS-08): under the line, drawing not included

Controls' line is at most 50 ms from press to the first visible reaction, before the display. This reading is the desktop program, headless: a press at a random moment to the frame with the first answer **handed to the renderer**. The draw is not timed. Median / 95th percentile, ms; two runs of 24 presses (light attack: one run).

| Action | Orb-style build (13 trial rows on) | Plain build (rows off) |
| :--- | :--- | :--- |
| Guard | 15 to 16 / 23 to 26 | 16 / 26 |
| Dash | 14 / 22 to 26 | 13 to 15 / 23 to 25 |
| Strike (stick flick) | 16 to 19 / 25 to 29 | 34 to 35 / 43 to 46 |
| Light attack | 16 / 22 | 17 / 25 |

- Every action is under 50 ms at the 95th percentile, so no stage or owner is named.
- **Watch:** a strike on the plain build is 43 to 46 ms before drawing. The trial row `fast_settle` is what brings it to 25 to 29. If that row does not ship, the strike has about 4 ms left for the draw.
- The drawn half waits for Orb's run of the one-click kit.

## Beam detail: Simple saves 1.6 ms on a wide beam in flight

Web build, built-in graphics, 1280x720, High, one frozen frame drawn 360 times. "Before" is 77c7f294e with the Beam detail change reversed. Mean ms, two runs.

| Scene | Before the setting | Full | Simple (Light) |
| :--- | ---: | ---: | ---: |
| Wide beam in flight | 17.34, 17.34 | 17.46, 17.50 | 15.74, 15.79 |
| Beam struggle | 9.89, 9.89 | 9.90, 9.92 | 9.43, 9.45 |

- Full costs 0.14 ms more than before in flight and nothing measurable in the struggle.
- Simple saves 1.7 ms against Full in flight and 0.5 ms in the struggle.

## Horde, wave 8, the sim's half: inside the design's line

`horde_gates.gd --prof`, headless, normal priority, seed 4001, medium; the parked horde chain on 77c7f294e (horde-core 99df9a88, director 03d2817e). Line: mean at most 1.0 ms and p99 at most 2.5 ms a tick. Two runs.

| Wave 8 | Mean | p99 | Max |
| :--- | ---: | ---: | ---: |
| Alone | 0.88 ms | 1.29 to 1.32 ms | 4.2 ms |
| With two | 0.97 ms | 1.44 to 1.49 ms | 4.3 ms |

With two the mean is 0.03 ms under the line. The picture's half can't be read until the camera and renderer handle away bodies.

## Loading (A-PERF-06): the processor's side only

Desktop program, headless, one run.

| | First start (empty data folder) | Later start |
| :--- | ---: | ---: |
| Launch to menu on screen | 14.8 s | 10.9 s |
| Start to match loaded | 0.9 s | not timed |
| Start to control (opening scene included) | 5.8 s | not timed |

- **11 to 15 s to the menu is long** for a desktop game on this processor. I have not found where it goes.
- A window and shader compiling are not in it; the one-click kit gives those.

## Frame record (A-PERF-04): web only

Plain web build, the game's computer-against-computer match (seed 4), 1280x720, vsync off, 2,340 frames. Mean / p95 / p99 / worst ms.

| Graphics | Frame time |
| :--- | :--- |
| Built-in graphics | 15.3 / 20.1 / 22.8 / 35.2 |
| Graphics card | 14.6 / 19.6 / 22.3 / 27.8 |

No frame over 50 ms. A windowed native record and memory are still not read.

## Collapse arms: void

The staged blasts hit nothing on 77c7f294e (window 8 moved the opening), so no run had a building fall: `runs/77c7f294e/collapse-void/table.txt`. Rendering's collapse-spike change is **not measured**. Frames over 50 ms in those runs landed on different ticks each run (707, 824, 840; 573; 867; none), with the time in the view update; they are not tied to a game event.

## Limits

One PC. Headless desktop readings leave out drawing. Web frame times are not the desktop program's.
