# planner-face: runs

Encounter, 2026-12-15.

**The tree:** `e86c642b6` (Orb's copy tonight), with `planner-face.patch`. "Orb's state" is the same tree after `tools/orb-state.mjs` (28 keys of 25 rows). One Godot process at a time, below normal priority, headless, with a fresh data folder each run.

## Reproduced

`planner_reads_check` on `e86c642b6`, main's data: the same two rows fail as on CI, with the same numbers (2,904 flights, 4 meet a face; 1,272 flights, 0 meet a face). 32 s.

## The cause

The same tree with `data/fight/horde.json` from `04cfa6272`, the last green run, before Game Design's speed change: **0 failed.** 4,392 flights with 18 meeting a face, and 2,820 with 11.

A probe printed, every 400 ticks of the 1-seat fight, the six nearest buildings and a flight from just in front of each:

- The fight stays at x 75,300 to 77,900, in the uplands. The nearest houses are at x 70,600 to 71,300.
- Those houses stand at a ground of about 1,600 to 1,670 and are 300 to 450 tall. The ground at their faces is 1,740 to 2,130, and 500 units in front it's 2,070 to 2,350: above their roofs.
- So no flight that starts on that ground meets a face. Every flight tried came back "no".

## Two fixes that didn't work

1. **Flying also from 500 in front of the six nearest faces,** 150 over the ground: still 4 and 0 on main's data. Those faces are below the ground, as above.
2. **The same at half the face's height:** still 4 and 0, for the same reason.

## The fix

Six more buildings per sample, in turn round the whole planet, each flown at from 500 in front of its face at half its height (or 10 over the ground there, if that's higher). And a sample every 23 ticks, not 37.

| Run | Verdict | Notes |
| :--- | :--- | :--- |
| Main's data | 0 failed (38 s) | 9,756 flights, 3,576 meet a face; 5,700 and 2,164; 0 different. Plans twice: 131 and 111, 0 different |
| `--negative-control` | 0 failed (25 s) | |
| Orb's state | 0 failed (40 s) | 6,912 and 3,246; 7,992 and 2,829; 0 different. Plans twice: 64 and 74 (with the old 37 ticks, one seat made 37 and failed) |
| A planted fault: the plain flight's drag nudged by 1 part in 10,000 | 2 failed | 3,581 and 2,166 flights different. Before the fix it was 9 and 0 |
