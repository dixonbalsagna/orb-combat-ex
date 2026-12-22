# Which moments a match really sends (event count), QA, 2026-12-21

For Narrative's situation audit (`docs/narrative/voice-lab/situations-that-happen.md`, section 4) and the Voice Lines Director. Main at `8f7bffde2` in Orb's state (57 keys, 0 wrong), computer against computer at Medium, 30 seeded duels (seeds 1 to 30), headless. Script `qa/godot/cue_count.gd`, tables `qa/cue-count.js`. 0 script errors. Full table: [duel-table.md](duel-table.md). Pile-On counts are in [../pile-reads/](../pile-reads/README.md).

**Read this first.** Each duel was stopped at 6 minutes of ticks, which is only about 5 min 10 s of match time (the sim's clock runs slower than the tick count through hit-stop and slow motion). The last length read ran to the end (`docs/qa/runs/6408dea1/plain-fight-duel-read/`, Medium, plain fight on: median 316 s, and 47% over by 311 s; here 11 of 30, 37%, within noise for 30 matches, on a somewhat different setup). So the short count of endings is this count's cap, not a change in length. Only 11 of 30 had ended in a K.O. by then, so **end-of-match moments (last stand, finisher, K.O.) are undercounted**; everything that happens all match is a fair count. A count is how often the sim sends the event, not how often a player hears a line.

## The moments asked for, duels

| Moment | Event | Per match | Matches with one or more | Reading |
| :--- | :--- | ---: | ---: | :--- |
| Parry | `parry` (and `cue:perfect_block` 25) | 41.7 | 100% | Constant |
| Transformation | `transform` | 5.6 | 100% | Constant; `transform_ready` 5.7 |
| Clash of shots | `shot_clash` | 1.8 | 70% | Common |
| Beams meeting | `cue:beam_meet` | 1.9 | 90% | Common |
| Beam struggle | `cue:beam_struggle` 1.9; `struggle_press` 1.2 | 1.9 | 90% (a press: 57%) | Common |
| Both shots cancel | `clash_draw` | 0.2 | 20% | Rare |
| Brink | `brink_enter` | 1.7 | 87% | Common (`brink_open` 67%) |
| Last stand | `last_stand_ready` | 1.5 | 87% | Common, at least (capped matches) |
| Finisher | `finisher_start` | 0.57 | 57% | About half, at least (capped matches) |
| Lodged in a building | `lodge` | 0.10 | 10% (3 of 30) | Rare |
| Wall slam | `wall_slam` | 0 | 0% | **Never:** the building-wall switch is off (`data/combat/depth.json` `walls`) |
| Ricochet | `ricochet` | 0 | 0% | Never in these duels |
| Ambush | `ambush` | 0 | 0% | Never |
| Juggle, slam | `juggled`, `slam` | 0 | 0% | Pile-On only |
| A body into a building | `building_hit` | 0.47 | 30% | Uncommon |
| Bystanders fleeing | `evacuate` | 12.0 | 60% | Parked for barks (pillar 5) |

## Why `first_blow` is not always heard

Heard in **24 of 30** duels. In all 6 misses the cause was the same: **another line had been spoken within the last 3 seconds** (the emitter's global gap). The match's first landed blow still marks `first_blow` as used (`ui/core/narrative_barks.gd` `_done_once`), so it is never tried again. Which line came before was not recorded. My earlier guess from reading the code (a heavy first blow losing the draw to the other heavy beats) happened in 0 of 30.

The fix, if it is wanted, is to mark `first_blow` used only when it is said, or to let it past the gap. That is Narrative's and UI's call.

`data/narrative/live_barks.json` has `enabled` false on main; the count forced it on.

## Not covered

Human play (the computer's habits decide how often beams, taunts and parries happen), Easy and Hard, matches run to their end.
