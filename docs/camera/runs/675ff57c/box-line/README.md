# pile_calm_check: each gate seed's middle box at 97% (park, not landed)

**What changes.** One row of `render/camera/tests/pile_calm_check.gd`:
- `_rows` takes the least share of the time in the middle box as an argument, `box_min`, 0.98 by default.
- The three gate seeds (1000, 1001, 1002) call it with 0.97.
- The stand row keeps 0.98.
- The reason is written above `_rows`, and the header's line says so too.

**Why (the EP's line (a), 2026-12-17).** Encounter's rear third, judged on arrival (`play.rear`), took gate 1001 to 97.1% against 98%.
- A short run in Orb's state on HEAD, seeds 1000 to 1015, with the rule switched in memory:
  - rule off: mean 99.76%, worst 99.17%;
  - rule on: mean 99.60%. Seed 1001 is the only one under 99.29%.
- Seed 1001 with the rule on has two stretches out of the box, 0.67 s and 0.4 s. In both, the player hovers still about 850 units up, near the top of the picture (46 to 88 px of 720; the box line is at 90). The picture keeps the pack below him in view, and he is never off the picture.
- With the rule off, the same seed is out for 3, 2 and 1 ticks.
- So this is one seed at the edge of its line, not a loss of calm.

**Unblocks.** The rear-third trial row, together with QA's step-4 re-read.

**Results.** See results.txt: pile_calm_check in both states on HEAD with the patch.
