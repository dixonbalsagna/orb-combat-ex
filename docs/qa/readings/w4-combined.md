# The window 4 combined read (QA, 2026-12-03)

**For:** the EP and Game Design. **Tree:** main `913f3587` (window 4; brink-close A, B and C are in it). **Before:** `wave1-window3.md` (02fc5163, the same seeds). Records: `docs/qa/runs/913f3587/w4-read/`.

**How.** 576 matches, computer against computer: Easy, Medium and Hard, switches off and on, 96 a cell (seeds 1001 to 1012, 2001 to 2012, 3001 to 3012, 4001 to 4012, each in both seatings). The on set is six switches (`landmark_swing`, `beam_trial`, `grab_charge`, `ballistic_shots`, `flee_rules`, `beam_segments`); the window 3 on set was five, without the last. Then the 60-match §5c batch (seeds 1 to 60, whole ring, switches as shipped, the computer at Easy). Probe: Simulation's `onarm_probe2_make.py` (committed as `263d782d`) over QA's `wave_read.gd`. Script and rows: `docs/qa/pending/w4-read/`.

**Corrected 2026-12-03 (row 13).** The first §5c run left `level=easy` out of its setup, so it played at the data's level, Medium, and its column against earlier batches (all at Easy) was not like for like. The batch was run again at Easy; row 13 and read-first item 5 below are that run (`5c-rows-easy.md`; the Medium run stays as `5c-rows.md`). Rows 1 to 12 name their level in the run and are unaffected.

**Validity.** Three jobs, below normal priority, while other sessions were capturing. No run is marked invalid: every figure here is a result of the deterministic sim, none is a timing, no match was ended by the wall clock, every chunk exited 0 and there were no script errors.

## Read first

1. **Row 2 trips, narrowly.** Medium with the switches off has a 10th percentile of **293 s** (floor 300). Pre-set: L4 back to 275, `dmgMul` stays. 10 of 96 matches ran under 300 s; a resample of the 96 puts the 10th percentile between 272 and 330, under 300 about half the time.
2. **Row 7 fails in one cell with no lever.** Medium with the switches on: brink to KO **43 s** (band 45 to 90; resample 39 to 52). The pre-set is keyed to Medium off under 40, and Medium off is 53. To Game Design.
3. **Length came down into the band, or close to it.** No match of 576 reached the 660 s cap. Medium and Hard medians are 395 to 486 s. Hard on is 486, 6 s over the band and under the 510 line, so fade lever (b) does not follow.
4. **Spell fade is 0.** Six on-arm matches showed wear lowered inside a flee spell; all six traced to the Rally's second wind after a survived finisher.
5. **§5c reads much as before window 4.** The cap and first-contact rows fail as the known fault (World's window 5 fix); slam and its tier row fail.

## The rows

| # | Row | Reading | |
| :--- | :--- | :--- | :--- |
| 1 | Length: median 360 to 480 s, p10 at least 300, p90 at most 660 (Easy is not the length row) | Medians off / on: Medium 395 / 407, Hard 464 / 486. p10: Medium **293** / 339, Hard 380 / 404. p90 467 to 559. Easy, reported: 490 / 506 | Hard on 6 s over, inside the 30 s lone-cell tolerance; Medium off p10 is row 2 |
| 2 | Medium off p10 at least 300 s | 293 s | **FAIL**: L4 back to 275 |
| 3 | Hard on median at most 510 s | 486 s (479 to 498) | PASS |
| 4 | No fade inside flee spells (on arm) | 0 after the trace. A spell was on for 85 to 99 s a match. Off arm: no spells (flee rules off). Fade while apart, wear a match, off / on: Easy 1,017,000 / 787,000, Medium 799,000 / 757,000, Hard 1,213,000 / 1,229,000 | PASS |
| 5 | A brink stretch with a turned back ends in a KO within 60 s more often than one with none | With a turn / none: Easy 46.2% (n=26) / 41.1%, Medium 60.0% (n=10) / 35.9%, Hard 57.1% (n=7) / 41.2%. No turns with the switches off | PASS on the figures; the samples with a turn are small and every interval overlaps |
| 6 | No brink over 3 minutes without an opening (Medium, Hard; Easy reported) | 0 of 576, Easy included. Longest 172 s (Easy on), 155 s (Hard on) | PASS |
| 7 | Brink to KO median, from the loser's first entry: Medium 45 to 90, Hard 35 to 90 | Off / on: Medium 53 / **43**, Hard 46 / 45. Easy, reported: 57 / 43 | **FAIL** (Medium on); neither pre-set lever trips |
| 8 | Row A: from a level start neither slot nor fighter over 60% | On, slot 0 / Protagonist: Easy 51.9 / 48.1% (n=185), Medium 52.2 / 45.4% (n=249), Hard 46.5 / 47.8% (n=157). Off there are only 6 to 14 level starts a level (Easy Protagonist 4 of 6, Hard slot 0 9 of 14): too few to read | PASS |
| 9 | Match wins by slot (a cell over 60% to Simulation) | 43.8 to 56.3% | PASS |
| 10 | Protagonist's wins 45 to 55% pooled | Off **51.0%** (147 of 288), on **49.3%** (142 of 288). Cells off / on: Easy 60.4 / 45.8, Medium 50.0 / 54.2, Hard 42.7 / 47.9 | PASS (Medium on is not over 60) |
| 11 | `brinkEscape`: Medium openings from a turned back at most 20% (on) | 6.7% | PASS |
| 12 | Destruction, beams, struggles, grabs | Below | reported |
| 13 | §5c | Below | known fault, and rows to read again after it |

## Before and after (02fc5163 to 913f3587; off / on)

| Measure | Easy | Medium | Hard |
| :--- | :--- | :--- | :--- |
| Length median s | 526 / 632 to 490 / 506 | 436 / 513 to 395 / 407 | 491 / 583 to 464 / 486 |
| p10 s | 462 / 504 to 433 / 424 | 350 / 442 to 293 / 339 | 416 / 495 to 380 / 404 |
| Brink to KO median s | 55 / 102 to 57 / 43 | 58 / 79 to 53 / 43 | 41 / 62 to 46 / 45 |
| First opening on the loser after his first entry, median s | 24 / 35 to 31 / 16 | 23 / 43 to 19 / 19 | 20 / 31 to 20 / 17 |
| Protagonist's wins % | 41 / 43 to 60 / 46 | 48 / 55 to 50 / 54 | 34 / 38 to 43 / 48 |
| Buildings fallen a match, all tiers | 95 / 79 to 84 / 58 | 81 / 97 to 71 / 70 | 71 / 109 to 64 / 83 |
| Beams fired a match | 16.4 / 23.1 to 14.8 / 18.9 | 11.8 / 22.1 to 10.9 / 17.4 | 9.6 / 21.9 to 8.4 / 17.6 |
| Struggles a match | 3.2 / 4.5 to 2.9 / 3.3 | 5.7 / 4.5 to 4.9 / 3.9 | 8.0 / 4.3 to 7.4 / 3.4 |
| Grab tries a minute | 0.42 / 0.30 to 0.38 / 0.36 | 1.48 / 1.26 to 1.37 / 1.24 | 3.02 / 1.72 to 2.99 / 1.76 |

These are the whole of what differs between the two trees (and, on, a sixth switch), so no single change is credited with a row.

**Row 12, destruction by the fight's tier (1 / 2 / 3 / 4), buildings a match.** Easy off 5.0 / 6.6 / 30.1 / 42.5, on 4.9 / 4.9 / 26.4 / 21.9; Medium off 3.8 / 5.4 / 21.2 / 41.1, on 3.6 / 4.0 / 21.0 / 41.6; Hard off 8.8 / 5.8 / 17.6 / 31.8, on 6.6 / 7.9 / 20.2 / 48.0. Easy on has the low tier 4, and fewer of its matches get there (68.8% against 85 to 98% elsewhere; the band is at least 60%). Full beam, struggle and grab rows: `table.md`.

## Row 13: §5c (at Easy)

| Row | 45bc16b8 to 913f3587 | |
| :--- | :--- | :--- |
| Bounces a bounced journey (1.0 to 1.3) | 1.05 to 1.04 | PASS |
| `5c.bounced`, tiers 3 and 4 (20 to 40%) | 26.9% [19.7, 34.1] | PASS |
| Over settle's cap for the sender's tier (0) | 179 of 1,001 to 205 of 1,067 (tier 1 132 of 266, tier 2 73 of 194, tiers 3 and 4 none) | FAIL, known fault |
| First contacts a ground bounce, tiers 1 and 2 (0) | 150 of 326 to 176 of 345 | FAIL, known fault |
| Halted of ground endings (40 to 65%) | 61.3 to 60.2% [54.4, 66.0] | PASS |
| Slam (8 to 18%) | 26.5 to 28.0% [23.1, 32.8] | FAIL |
| Slam, tiers 3-4 at least tiers 1-2 | 26.9% (n=182) against 29.2% (n=154) | FAIL |
| Journeys with a seen tumble (30 to 60%) | 53.4 to 57.4% [49.0, 65.4] | inside the band; the tool marks it FAIL because the interval's top passes 62 |

By tier 1 / 2 / 3 / 4: slam 31.9 / 25.4 / 29.7 / 23.5%; halted of ground endings 64.6 / 68.0 / 53.8 / 53.1%. Slam and halted are read again after World's cap fix, before any lever moves. Already failing on 45bc16b8 and still failing: against a wall 1.2% (5 to 15), caught 8.0% (15 to 30), flights off a crater lip 0.14 a minute (0.4 to 2.5), off any terrain 0.22 (1.5 to 5).

## Also seen (not among the 13 rows)

- **Winded.** Worst single match, on: Easy 32.4% of the match winded, Medium 28.8%, Hard 12.7% (band: at most 15%). Fighter-matches over 15%: Easy 7 of 192, Medium 3, Hard none (window 3: 0, 5, 0).
- **If L4 goes back to 275** every cell gets longer. Hard on is at 486 now, so it needs reading against 510 again.
- **Winded by role** (Game Design recast the row): all 10 over 15% were fleers, none a chaser (`winded-by-role.md`).
- **Rows outside §5c** that passed in the 14 November batch and fail now are sorted in `batch-regressions-2026-12-03.md`.

## Not read

The gravity well (needs scripted-pad or human matches) and Encounter's count of hunting strings that end with no send. No human has played any of this.
