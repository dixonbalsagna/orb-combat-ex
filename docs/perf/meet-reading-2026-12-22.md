# Does the meet slow a Pile-On? (2026-12-22)

Performance and Platform, at the EP's request. **No: the sim's tick and the drawn frame read the same with the meet on and off.**

The meet is the trial row "meet": bodies hit buildings with the solid walls off. Read on main b8dc421f9 in Orb's state (`tools/orb-state.mjs`), as two release programs: the row on, and the row set back (`meet.enabled` false, `repeatMarks` 0). One run at a time on the development machine; the sim runs headless, 02:05 to 02:15.

## The sim's tick

A two-seat Pile-On near a town (`chase_pad.gd`, brawl), 7,200 ticks, seeds 1 to 4, each twice, on and off in turn. "Late" is the second half of the match. Milliseconds, pooled; 15 of 16 runs counted (one meet-on run was thrown out for load and its repeat stands).

| | Median | Mean | p95 | p99 | Worst |
| :-- | --: | --: | --: | --: | --: |
| Late, meet off | 1.25 | 1.54 | 3.23 | 5.68 | 17.5 |
| Late, meet on | 1.27 | 1.54 | 3.19 | 5.57 | 16.5 |
| Whole match, meet off | 1.30 | 1.58 | 3.22 | 5.61 | 76 |
| Whole match, meet on | 1.35 | 1.63 | 3.27 | 5.72 | 70 |

The whole match's worst tick is the first one (the match starting), in both.

**The index does grow.** Both start at 375 buildings and both shrink as the match goes on. At the end:

| Seed | 1 | 2 | 3 | 4 |
| :-- | --: | --: | --: | --: |
| Meet off | 174 | 182 | 103 | 174 |
| Meet on | 214 | 220 | 133 | 214 |

That is 30 to 40 more late in the match, the same as Simulation counted, and it costs nothing I can measure.

Other work ran on the PC until about 02:09 (a disk count and a content screen). The runs from those minutes agree with their later repeats (medians within 0.1 ms), so they stand.

## The drawn frame

The built program in an off-screen window at 1280x720 (`window-guard.mjs`, `--bench`, vsync off), the same Pile-On with the network's setup, 90 seconds a run, seeds 1 to 3, on and off in turn, 02:17 to 02:30. All 6 counted. Main-thread milliseconds, pooled.

| | Median | Mean | p95 | p99 | Worst |
| :-- | --: | --: | --: | --: | --: |
| Late, meet off | 14.02 | 14.80 | 22.70 | 31.66 | 72 |
| Late, meet on | 13.82 | 14.58 | 22.67 | 31.05 | 96 |
| Whole run, meet off | 14.16 | 14.95 | 22.67 | 30.08 | 72 |
| Whole run, meet on | 14.08 | 14.75 | 22.27 | 29.44 | 96 |

The one 96 ms frame is three slow frames in a row in seed 1 with the meet on; no building was hit in or beside them. The same seed with it off had a 72 ms one. Read the table as a comparison only: the guard runs the program at below-normal priority, so the sizes are not a budget reading, and I don't trust the card's measured time from a hidden window.

**Every drawn run ended in a segmentation fault at quit (exit 139), meet on and off alike,** after its figures were written. The headless runs ended cleanly. These programs carry my timing hooks, so it does not show that Orb's copy does the same.

## What this does not cover

- **A burst of many bodies hitting buildings at once.** These matches had 1 to 6 building hits each. This reading is the standing cost of the row being on; `crash-bench.mjs`'s staged volleys would show the burst, and were not run.
- A slower PC.
- A fourth drawn seed: stopped after three to leave room for the piece bench.
- The network's rewind with the meet on was timed only as part of these runs (no state mismatch in any rewind); it was not the question.

## Run it again

    node docs/perf/tools/pileon-chase/prepare.mjs --out <new> --rev b8dc421f9 --orb-state --export [--set data/fight/meet.json:enabled=false --set data/biomes/brunt.json:repeatMarks=0]
    bash tools/godot-run.sh --program <new>/tree/build/win/orb-combat-ex.exe -- --seed=1 --mode=brawl --ticks=7200 --out=<file> --csv=<file>
