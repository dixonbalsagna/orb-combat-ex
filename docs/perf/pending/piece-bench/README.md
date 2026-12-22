# The piece bench: what would kill the broken-ground plan (2026-12-21)

Performance and Platform, at the EP's request. **Written, not run, never parsed by Godot: there is no result yet.** It tests one part of [the plan](../../../../research/planet-ground/BUDGET.md): flat pieces on today's smooth bowl, handed over in rings from the middle outward.

## What would kill it (set before any result)

Everything is **added** to the same scene with the bowl alone. The reading is scene 4: four overlapping craters of 700 pieces each, with twelve moving stand-ins.

| Number | Fits | Over budget | Kills the plan |
| :-- | :-- | :-- | :-- |
| Worst frame from a blow to its last ring (the middle one of the repeats) | up to 2 ms | over 2 ms | **over 4 ms** |
| Frames from a blow to its last ring | up to 20 | over 20 | **over 30** (half a second: the dust has gone) |
| A frame at rest, all pieces in (processor plus card) | up to 0.5 ms | over 0.5 ms | **over 1.5 ms** |

**The plan is dead if every one of the six ways has at least one number in the last column.** The bench prints that verdict itself.

- 2 ms is the [ground budget](../../planet-ground-budget.md)'s limit for a crater's own frame, and the frame is already over its limits. 4 is twice it, on one fast PC that says nothing about a slower one.
- 20 and 30 frames are the dust: Research's "done by frame 20".
- Draw calls are printed and are not a number of their own: they count through the time.

**Already known from arithmetic:** 700 pieces at 0.08 ms each is 56 ms of work, so **the 1 ms slices need about 60 frames and fail the 30-frame line.** They stand only if the outer rings may arrive late, or a blow has under about 300 pieces. So in practice the plan rests on the second thread.

## What it does

| | |
| :-- | :-- |
| Handovers | **a** a mesh per ring; **b** a multimesh a crater (one shape, each piece's outline from a small texture); **c** a mesh a crater, rebuilt once a ring |
| Rule | each on a second thread, and in 1 ms slices on the main one; one finished ring handed over a frame at most |
| Scenes | 1: one crater, 8 times. 4: four overlapping craters, their middles 0.6 to 1.4 radii apart, 4 times; a new blow drops the older pieces it reaches on its own frame, which each way pays for differently |
| Frame | native, Compatibility renderer, 1280x720, held at 60 so a frame is a game frame |
| Prints | worst frame, frames to the last ring, draw calls, the at-rest cost (processor and card), the measured time a piece |

**The rule is a stand-in.** Each piece burns 80 µs (`--piece-us`; soil's spokes are about 250) and then writes its 37 points. It is not Research's rule, whose GDScript port is not in the repo. So the bench judges the handing over and the threading, not the rule's speed. The writing adds perhaps 10 to 20 µs a piece (guess), printed as measured.

**Not in it:** the game's own frame, its tile shader's bowl, per-pixel rock layers, outline noise, dust, and soil's torn edge. A pass here says the pieces can be delivered, not that the ground is paid for.

## Running it (quiet window after the copy; no Godot before)

    node docs/perf/pending/piece-bench/run.mjs prepare --dir <new scratch folder>
    node docs/perf/pending/piece-bench/run.mjs check --dir <that>     # headless: first parse; numbers mean nothing
    node docs/perf/pending/piece-bench/run.mjs run --dir <that>       # one off-screen window, about 4 to 5 minutes

`run` goes through `tools/machine/window-guard.mjs` as a built program with `--bench`, which its allow-list already takes: **no change to Tools' files.** The game is not touched: the bench is its own small project in `project/`. A reading counts only if the guard's proof holds. The proof file holds window titles, so it stays in scratch.

The guard runs it at below-normal priority, so the PC must be quiet. A worst frame that stands far above the middle one is the PC, not the bench: run it again.
