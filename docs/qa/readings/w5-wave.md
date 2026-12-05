# The window 5 wave read (QA, 2026-12-04)

**For:** the EP, Game Design, Simulation. **Tree:** main `4d920283`. **Before:** window 4's (`w4-combined.md`, `913f3587`, the same seeds). **Ruling:** `docs/design/rulings-2026-12-04.md` (3). Records: `docs/qa/runs/4d920283/wave/`.

**How.** As the last wave read: 576 matches, computer against computer, Easy, Medium and Hard, the six trial switches off and on, 96 a cell (seeds 1001 to 4012 in four blocks, both seatings). Probe: Simulation's `onarm_probe2_make.py` over QA's `wave_read.gd`, which now also records the mood, the acts and the act on the brink's tick (laid over the commit; the game is the commit's). Three jobs, below normal priority, alongside other sessions' runs. No match was ended by the wall clock and no run had a script error. The §5c batch was not asked for and not run.

## Medium, plainly

| Medium | Median | 10th percentile | Band |
| :--- | ---: | ---: | :--- |
| Switches off | **323 s** (311 to 334) | **247 s** (resample 236 to 274) | median 360 to 480; p10 at least 300 |
| Switches on | **304 s** (295 to 320) | **240 s** (resample 221 to 260) | |
| Window 4, off / on | 395 / 407 | 293 / 339 | |

**The pre-set triggers: L4 from 300 back to 275.** Both of its conditions are met, on both arms, and neither interval reaches the line. 68 of 96 matches ran under 360 s with the switches off, 80 of 96 on.

**275 will probably not be enough (an estimate, not a run).** If length goes with the wear, 275 adds about 9%: Medium about 352 s off and 332 on, still under 360; Hard about 440 and 473, inside 510. At 250, about 20%: Medium 388 and 365; Hard about 485 and **521**, over 510 with the switches on. The step after 275 will want its own read.

## The other lengths

| | Median s, off / on | 10th percentile, off / on | |
| :--- | ---: | ---: | :--- |
| Hard | 404 / 434 (was 464 / 486) | 329 / 345 (was 380 / 404) | PASS, inside 360 to 480 and under 510 |
| Easy (reported; not the length row) | 260 / 257 (was 490 / 506) | 213 / 203 (was 433 / 424) | about half of window 4's |

No match reached the 660 s cap.

## The rows of the last read

| # | Row | Reading | |
| :--- | :--- | :--- | :--- |
| 1 | Length (median, p10, p90 at most 660) | above; p90 396 / 386 at Medium, 483 / 524 at Hard | **FAIL** at Medium |
| 2 | Medium off p10 at least 300 | 247 | **FAIL** |
| 3 | Hard on median at most 510 | 434 | PASS |
| 4 | No fade inside flee spells (on) | 0: seven matches showed some, all seven the Rally's second wind (`fade-trace.txt`) | PASS |
| 5 | A turned back on the brink costs more | KO within 60 s, with a turn / none: Easy 46.9 / 28.4% (n=32 turns), Medium 50.0 / 33.0% (n=6), Hard 50.0 / 38.5% (n=4) | PASS on the figures; very few turns now |
| 6 | No brink over 3 minutes without an opening | 0 of 576; longest 105 s | PASS |
| 7 | Brink to KO median (Medium 45 to 90, Hard 35 to 90), off / on | Medium 51 / 49 (resample 45 to 56, 38 to 58), Hard 50 / 44 | PASS (Medium on was 43 at window 4) |
| 8 | Row A, struggles from a level start | On, slot 0 / Protagonist: 45.8 / 52.5, 49.0 / 52.6, 46.6 / 47.2%. Off has 4 to 17 level starts a level: too few | PASS |
| 9 | Wins by slot | 40.6 to 57.3% | PASS |
| 10 | Protagonist pooled 45 to 55% | off 50.3%, on 48.3% (Medium cells 43.8 and 42.7) | PASS |
| 11 | Medium openings from a turned back at most 20% (on) | 2.4% | PASS |
| 12 | Destruction, beams, struggles, grabs | `table.md`. Buildings fallen a match, off / on: Easy 68 / 59, Medium 59 / 58, Hard 57 / 88 | reported |

## Calm, the acts and the brink (Medium binds)

| | Medium off | Medium on | Band |
| :--- | ---: | ---: | :--- |
| Calm share of match time | **48.4%** | **47.4%** | 20 to 40: FAIL (as ruled, read again once length is back) |
| Tense / Frenzied | 46.0 / 5.7% | 44.7 / 7.9% | 40 to 65 / 5 to 20: PASS |
| Act 2 / act 3 begin, median s | 113 / 182 | 113 / 171 | 90 to 150 / 150 to 240: PASS |
| Act 4 begins (reported) | 258 | 237 | |
| The brink plays in act 4 | 96 of 96 | 96 of 96 | all: PASS |

**The brink row fails at Easy, once an arm:** 95 of 96 each (seed 2002 swap, seed 3007 default; act 3 on the brink's tick). Hard is 96 of 96 both ways. The parked `brink-act` patch is for this, ruled into the next golden window.

## Newer rows

| Row | Reading | |
| :--- | :--- | :--- |
| No chaser winded over 15% of a match | none; one fleer over it (Medium) | PASS |
| After a flee spell, winded while neither fleeing nor chasing: median 10 s or less, longest 30 s or less (on) | Easy 17.1 / 19.1 s (4 stretches), Medium **17.7** / 24.1 (7), Hard 5.7 / 11.6 (13) | **FAIL** the median at Easy and Medium; very few stretches |
| Flight strikes land clean, 35 to 55% (Medium, Hard) | Medium 34.4 off, 43.6 on; Hard **23.3** off, **30.8** on | FAIL at Hard, and Medium off by 0.6 |
| Flight strikes countered, 10 to 25% | 14.7 to 25.0% | PASS (Hard off sits on the ceiling) |

## Also seen

**Fewer fights reach tier 4.** A fighter reached it in 55.2% of Medium matches off and 57.3% on (the table's band is at least 60%; window 4 read 85 and 93%). Easy 33 and 38% (was 90 and 69), Hard 91 and 92% (was 98 and 97). Shorter matches end before the climb is done.

## Limits

Computer against computer. No human has played any of this. The scripted-pad rows and the gravity well are not in this read.
