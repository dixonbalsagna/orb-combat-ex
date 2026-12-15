# Refill 12: the read before tonight's copy

Encounter, 2026-12-15, for the EP and Game Design.

**The tree:** main `0bc50e869` + Game Design's `docs/design/pending/refill-12/refill-12.patch` (`respawn.ticks` 30 to 12; the entrance stays at 2.0). **Orb's state** is `tools/orb-state.mjs` on it (28 keys of 25 rows: `farFlatOut` and the eased entrance on).

**The probe:** `pile_refill.gd.txt`, my two-seat probe (`../../e86c642b/pile-two-seats/`) with one more timer: from a place's fall to its replacement coming into a picture 20 body heights wide round the first player. Medium, the mixed fighting pad, seeds 1001 to 1006, run to the end. One Godot at a time, below normal priority, headless, with a fresh data folder each run.

## One player, Orb's state

| | Read | Game Design's line |
| :--- | :--- | :--- |
| Health lost in a run | 39% (38 to 40) | 20 to 45% |
| Run length | 7.26 min (7.16 to 7.42) | 6 to 9 min |
| Fall to replacement in the picture | median 32 ticks, middle half 32 to 33, 90th 38 (824 falls) | near 30 |
| Blows landed a minute | 25.0 (23.4 to 26.2) | |
| Wind-ups a minute | 63 | |
| Knocked down | never | |

## Two players, Orb's state

| Per player | Refill 12 | Refill 30 (this morning's copy) | Old pack |
| :--- | ---: | ---: | ---: |
| Blows landed a minute | 13.7 and 12.2 | 6.0 and 7.2 | 17.4 and 17.7 |
| Health lost | 17% | 9 and 10% | 24% |
| Own body within 8 body heights | 69 and 68% | 56 to 57% | 79% |
| A lane free and no circling own body within 8 body heights | 43 to 45% | 56 to 57% | 32% |
| Run length | 6.21 min | 6.26 min | 6.23 min |
| Fall to replacement in the picture | median 32 ticks, 90th 34 | | |

## horde_check

| Run | Verdict |
| :--- | :--- |
| Orb's state (`--trial`) | 293 checks, 0 failed (1,009 s). T22: the rule 0 (110 carried); the control finds its case on seed 48 |
| Main's data | 292 checks, **1 failed** (860 s): T14 (below). T22 passes, its control on 3 seeds |
| Main's data, with [t14-pre](../../../pending/t14-pre/) | 292 checks, 0 failed (835 s) |
| Orb's state, with t14-pre | 293 checks, 0 failed (978 s) |
| T14 alone, with t14-pre and a planted fault (a press never keeps a target in reach) | 2 rows fail, as they should |

**T14.** Seat 1 at tick 1660 (seed 7, two players, wave 5) pressed with its target past the lunge's reach (1,381 against 1,333), and the enemy on it (128, within 150) took the press. That is the game's rule. Inside the same tick the target flew 118 units nearer and the new body 20 away, and the row read the distances after those moves. A check race, fixed in t14-pre.
