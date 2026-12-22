# Research's ground hybrids, timed in a quiet window (2026-12-18)

Owner: Performance. The EP's brief: repeat `research/ground-hybrids/bench.mjs` on the card and, with `--igpu`, on the built-in graphics, because Research's own figures (`docs/research/ground-hybrids-2026-12-18.md`) were void by the load rule. Return the cost of H1, H2 and H1+H2 per GPU.

## Answer

Added milliseconds a frame over step 1's paint, at 1280 by 720, the sketch's 8 conditions (scene and stress pieces, light and heavier ground, the game's and the low view), two runs each:

| | **Graphics card** | **Built-in graphics** |
|---|---:|---:|
| bare frame (step 1 paint) | 0.05 to 0.13 ms | 1.42 to 8.61 ms |
| **H1** broken pieces | under 0.01 (0.00 to 0.01) | **+0.01 to 0.08** (median +0.04) |
| **H2** see-into grooves, 8 segments | **+0.01** (0.00 to 0.01) | **+0.39 to 0.50** (median +0.44) |
| **H1 + H2** | **+0.01** (0.01) | **+0.42 to 0.54** (median +0.48) |
| H3 cut and wall (for reference) | +0.01 to 0.03 | +0.28 to 0.51 |

- **On the card all three cost about a hundredth of a millisecond:** the card is not the limit and the reading is at the clock's grain; read it as "nothing".
- **On the built-in graphics H1 is free, H2 is the cost, and H1 and H2 together are about half a millisecond.** That agrees with Research's void figures (H2 +0.45 to 0.50, H1+H2 +0.50 to 0.56).
- On the built-in graphics' bare frame the sketch's own cost varies from 1.4 to 8.6 ms (the heavier-ground stand-in); the added cost stays the same size in both, so it does not grow with a heavier ground.
- Against the web build's median frame on these built-in graphics, which Research took from `docs/perf/ground-by-band-and-heat-2026-10-23.md` as 6.8 to 8.8 ms, +0.42 to +0.54 ms is about 5 to 8%. I did not re-measure that frame.

## Validity and method

- Both GPUs, **two runs each, all four valid by the load rule** (processor load 29 to 39% before and after, fewer than 4 Godot programs running (2 were), no other capture browser running, one browser at a time, through Tools' launcher at below-normal priority). The runs started after 03:30 once the machine had been under 45% three checks in a row; the machine was not idle, only under the rule.
- The page confirmed the card each time (the graphics card; the built-in graphics, ANGLE Direct3D 11). 200 frames and 5 interleaved rounds a figure, the median of the rounds, the card synchronised every 8 frames.
- The two runs agree: the largest difference between them in any one condition for H1+H2 is 0.005 ms on the card and 0.031 ms on the built-in graphics.
- The bound on each groove segment is on (the page's default; the bound leaves the picture identical, byte for byte, in Research's note).

## Limits

- It is Research's sketch, not the game: plain hills, two bowls, flat tones, two boxes. Performance's frame bench on the real build is still the check before any of it ships, as for step 1.
- It times the card's work through the web page; the processor's share (none for any of the three, by Research's design) was not measured here.
- One PC (Orb's). Nothing is said about any other card (ADR 0013); Research's arithmetic for other chips was not repeated.

## Files

`docs/perf/runs/4eb1ad166/ground-hybrids/`: `bench-card-run1.json`, `bench-card-run2.json`, `bench-igpu-run1.json`, `bench-igpu-run2.json` (every figure, each run's load before and after) and `wait-and-run.mjs` (the waiting and retrying wrapper).
