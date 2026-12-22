# Aiming a charged blow at a house: before and after Encounter's park (QA, 2026-12-22)

For Game Design and Encounter. The EP has left the aimed smash out of today's copy. The build is `03c08c13e`; "after" is `docs/director/pending/aimed-smash` (sha256 `e09bdd9a...`, its switch on). One player in a Pile-On on a headless tree, driven through the pad, tier 1: get near an enemy, hold the blow to the last flash, let go with the left stick held at a house (`held`), with no stick (`still`), flicked at the end (`late`) or with the right stick (`rs`). No picture was looked at.

## The number Game Design needs: most houses a player sees never count

67 charged blows, two match seeds, the pilot not choosing its spot by eligibility. **All 67 had a building standing within 15 bh ahead, past the enemy. 2 had one the game could take.** (`count.txt`)

| What rules a building out | Share of all buildings counted (2,458) |
| :--- | ---: |
| In front of the street (toward the camera, outside the fight's depth) | 1,396 (57%) |
| Behind the street | 765 (31%) |
| The enemy is above its roof | 227 (9%) |
| Not a house | 62 (3%) |
| Past the 45-degree angle | 4 |
| Too far (beyond 15 bh): not counted, the list stops at 15 | - |
| Eligible | 4 |

Where height ruled a building out, the enemy was over its roof by a middle value of **6.6 bh** (1 to 3 bh: 20 cases, 3 to 6: 79, over 6: 128, under 1: none). Across the 42 blows with a height refusal and nothing eligible, the closest miss was a middle 5.6 bh. These are not near misses.

Whether each of those buildings is on the screen was not checked.

## What the park does (`after.txt`)

**Four ways, same pilot and seed as the "before":**

| Way | Blows | Building smashes, before | after |
| :--- | ---: | ---: | ---: |
| Stick held at the house | 21 | 0 | 0 |
| Stick still | 20 | 0 | 1 (the ordinary planner; the aim is not used with no stick) |
| Flicked at the end | 20 | 0 | 2 |
| Right stick | 20 | 1 | 1 |

All 4 after-smashes arrived, and **all 4 went into houses behind the street**. None on the camera's side.

**Restaged: stick held, a hold only where a house is in the fight's depth with its roof not below the enemy, the pilot kept low:**

| | Blows | Smashes offered | Planned | Arrived |
| :--- | ---: | ---: | ---: | ---: |
| Before | 26 | 0 | 0 | 0 |
| After | 24 | 2 | 1 | 1 |

**The held sends where the pick listed a house** (all tier 1, all let go at level 2: the pilot lets go when the charge can go no higher, by level or by ki; `count.txt`, replayed from the run's own saved match):

| Sim tick | Houses listed, distance from the player | What happened |
| ---: | :--- | :--- |
| 3562 | 5.5, 9.3, 12.2 bh, all 7 bh uphill of the enemy | 5.5: the arc comes down at the foot of the wall. 9.3: **0.7 bh short** at its best arc. 12.2: **3.6 bh short** |
| 3957 | 4.2 bh | **not short: every arc goes over the roof**, by 0.4 to 1.7 bh |
| 5326 | 11.4 bh | reached and hit |
| 7432 | 8.6, 11.2 bh | 8.6: an arc reaches the wall and a later check refused it (way blocked, ground on the way, or a glancing hit; which was not logged). 11.2, 5 bh uphill: **2.6 bh short** |

Encounter's staging (24 of 48) releases at level 3 near the ground. These released at level 2, mostly against houses uphill of the enemy or close above it.

## The stop on a held charge (old stop, the park's)

"Should stop": marked enemy, not sent flying, within 45 degrees when the charge starts and within 0.85 bh of the player's height when level. Still flown past: 4 of 11, 3 of 9, and restaged 2 of 7 (4 of 14 before). No gain seen. Why it let go (`after-refusals.txt`): in two the stop never ran (no picked target), in the others it released as "over 45 degrees" close in. Not rerun on Encounter's new stop: their run of this pilot has 11 of 17 past the enemy.

## Do not quote the earlier "1 in 112"

The first "before" (`before.txt`) staged "a house within 15 bh ahead" at any depth and any height. Most of those the game's pick never considers, so **1 smash in 112 is not how often a player can aim a house**. It stands only as a like-for-like count of charged blows that became building smashes.

## Mistakes in this run, so they are not repeated

- The staging counted houses at any depth (first before and after).
- One probe line dropped the log line of every building smash, so one four-way "after" table showed none (rerun).
- The first restaged filter never read the enemy's height (rerun).

## Run it again

A scratch tree of the commit, the park applied without `.github`, `tools/orb-state.mjs` on it, then `why.js` (before) or `why-after.js`, `why-refusals.js`, `why-far.js` (after): printing only. Then `QFIXED=1 QSEED=<seed> [QELIG=1 QCAP=200] bash docs/qa/pending/copy-smoke/run.sh 03c08c13e <work> - mix1|staged1`, with `<work>/copysmoke-03c08c13e/tree` being that tree. `mix.js`, `cls.js` and `raw.js` read the logs. Seeds 1017191 and 6773231. Two runs on one seed are close but not identical.
