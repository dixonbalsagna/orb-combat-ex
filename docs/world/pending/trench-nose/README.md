# trench-nose

Goes on top of `trench-by-force` (with its Tools grant) and `trench-paths`. The switch stays off.

## What it changes

- **The scoop opens where the body touched.** While the body is not yet far enough past for a whole piece, a round piece sits on the touch, reaching no nearer than a column behind the body and as deep for its width. So a skid that stops short still marks, and nothing is dug under or ahead of the body.
- **The roll's furrow has no side at 45 degrees.** It is one column wide, so it is now only as deep as `maxSide` allows (about 0.26 body heights).
- **The heap's height comes from the depth where the body touched** (times `heightShare` 0.5), as Game Design ruled. Before, it took half of the depth where the trench ends.
- **`trench_check`:**
  - The groove row reads the columns in the direction of travel. It read east of the body, which is behind a body thrown west: that was the 1.61.
  - New rows: the finished heap by tier; every throw that slid more than three columns leaves a trench; no thrown piece has a side over 0.95.
  - The two fought rows are a note where no skid in the seeded matches slides.

No closing cut: a skid turns into a roll before it stops, so it would never run.

## Measured, on Combat's throw probe (2026-12-22)

- **No throw is lifted by the trench.** Toward and down, tiers 1 to 4, 16 throws: 15 move exactly as with nothing dug by the skid (bounces, length, ticks, time off the ground, lips), and the other is off the ground for less (3 ticks against 9). With today's trench (switch off), 15 of the 16 differ.
- **Hops that remain come from the ground,** not from the trench: four of the down throws and two of the toward ones hop the same with nothing dug.
- **At a long hop there are two trenches.** Down, tier 4: off the ground from 7 to 27 body heights, and the ground is untouched from 6 to 21 (the second trench's rounded start reaches back under the end of the flight). Where he comes down already rolling, there is one trench and then only the roll's furrow.
- **Sizes, down throws, width by depth in body heights:**

| Tier | Scoop | Just past the scoop | End |
|---|---|---|---|
| 1 | 4.5 by 0.6 | 2.8 by 0.7 | 2.4 by 0.5 |
| 2 | 5.3 by 0.7 | 3.6 by 1.0 | 2.9 by 0.7 |
| 3 | 7.5 by 1.2 | 4.5 by 1.4 | 3.4 by 0.9 |
| 4 | 11.0 by 1.7 | 6.4 by 2.0 | 4.1 by 1.2 |

  The scoop reaches about 1.5 to 1.7 times the trench's width, not a full 2, because it can't reach behind the touch. `body.scoopLengths` is the number if Art wants it wider.
- **Heap, down throws:** 0.41, 0.58, 0.80 and 1.12 body heights at tiers 1 to 4 (ruled 0.4, 0.6, 0.8, 1.1).

## `probe-ends.patch` (Combat's file, for Combat or the EP)

`docs/combat/runs/the-throw/throw_probe.gd` runs, but its trench-ends reading misreads. This mends it:

- it counted the roll's furrow as trench (its filter allows for 8 units; a furrow is 32);
- it took the first small piece as the touch, so it now takes the widest of the first eight;
- it asked the trench's depth of the scoop, which by design is no deeper than the trench, so it now asks it just past the scoop.

With it, on the down throws: 5 pass, 3 fail. One fail is a scoop 1.47 times the width against the probe's 1.5. The other two are throws that hop straight after the touch, which is the ground's doing.
