# Combat overhaul wave 1: balance read with the trial switches off and on (QA, 2026-11-30)

**For:** the EP, ahead of Orb's next trial build. **Answered by Game Design:** `docs/design/wave1-balance-read.md`. **Tree:** main b359275d (the commits after it, up to this run, changed no sim or data).

**How.** The computer plays both fighters at one level, on the game's default planet, set up as the game sets up a match. All five switches off (main as it is) against all five on: `beam_trial`, `grab_charge`, `ballistic_shots`, `flee_rules`, `landmark_swing` (flipped in a scratch copy by `tools/trial-switches.mjs`; every run reads back from the sim which are on). Seeds are the same off and on; half the matches have the fighters in each other's slots. Headless, below normal, three jobs, data folders isolated. The PC was at full load, which changes how long a run takes and not what it plays.

Tools: `qa/godot/wave_read.gd`, tabulated by `qa/wave-read.js`.

## Final (96 matches a cell, 576 matches; no errors, none cut off by the clock)

Full table with every row and interval: `docs/qa/runs/b359275d/wave1/final-table.md` (the first block alone: `interim-table.md`). At this size a gap under about 10 points is noise.

| Measure (off -> on) | Easy | Medium | Hard |
| :--- | :--- | :--- | :--- |
| Match length median, s (band 360 to 480) | 667 -> 671 | 559 -> 555 | 646 -> 665 |
| Reached the 660 s time cap | 73 -> 79% | 17 -> 14% | 44 -> 60% |
| Share of match time running | 6.8 -> 4.9% | 10.0 -> 7.8% | 7.8 -> 7.0% |
| Running spells that get away | 26 -> 23% | 27 -> 25% | 25 -> 25% |
| Grabs a minute | 0.41 -> 0.39 | 1.49 -> 1.33 | 3.22 -> 2.03 |
| Struggles a match | 2.9 -> 3.4 | 5.1 -> 4.0 | 7.8 -> 3.7 |
| Struggles ending on time | 61 -> 90% | 56 -> 92% | 54 -> 95% |
| Struggle won by the side ahead at the start (row A) | 65 -> 60% | 61 -> 75% | 72 -> 97% |
| The bigger beam stage starts ahead (row D) | 32% | 32% | 32% |
| The bigger beam stage wins (row D) | 43% | 41% | 33% |
| Beams left part-way or dodged, a match | 0.4 -> 6.0 | 0.3 -> 7.5 | 0.1 -> 7.6 |
| Shots reaching a fighter that he dodges | 21 -> 4% | 17 -> 4% | 16 -> 4% |
| Finisher openings from a turned back (flee rules on) | 88% | 77% | 51% |
| Buildings fallen a match | 141 -> 30 | 121 -> 51 | 122 -> 89 |
| Slot 0 wins (fair is 50) | 49 -> 55% | 49 -> 50% | 48 -> 54% |
| PROTAGONIST wins (band 45 to 55) | 43 -> 39% | 47 -> 31% | 42 -> 44% |

## What stood out

1. **Hard struggles are settled before they start:** with the beam trial on, the side ahead at the start wins 97% on Hard (346 struggles). Where the beams' stages differ, **the bigger beam starts ahead only about 32% of the time** and usually loses.
2. **The computer on the brink runs.** With the flee rules on, 88% (Easy), 77% (Medium) and 51% (Hard) of finisher openings come from a turned back, almost always while running; it is the first brink opening of 74% of Medium matches. The computer was never winded in 288 matches.
3. **Destruction falls** by about 80% on Easy, 60% on Medium and 27% on Hard. The beam trial does it (below).
4. **The computer does not sidestep the ballistic shots** (dodges 16 to 21% -> 4%). To re-read after Encounter's seeker sidestep lands.
5. **Length is over the band at every level, both ways.** Easy was already 670 s on 2026-11-20 (`cityhold-city-read.md`), so that is not new. Hard reaches the time cap more often with the switches on (44 -> 60%).
6. **The Protagonist loses more often than the Rival:** pooled over levels 43.8% (38 to 50) off and **37.8% (32 to 44) on**, under the 45 to 55 band; Medium on is 31%. The intervals off and on overlap, so that the switches cause it is not shown.

No slot skew: slot 0 wins 48 to 55% in every cell. **Not seen:** the computer never reaches for a grab from too far or into a full charge, so those protections do not show against it. The brink-to-finish time (F6) was not recorded in these runs.

## Destruction, one switch at a time

Computer against computer, the same 12 seeds with each switch alone (`docs/qa/runs/b359275d/wave1/destruction-isolation.md`). **The drop is the beam trial.**

| Buildings fallen a match (95%) | Easy | Medium |
| :--- | :--- | :--- |
| All off | 136 (115-160) | 118 (91-149) |
| `beam_trial` alone | **37 (27-46)** | **61 (46-79)** |
| `grab_charge` alone | 122 (90-157) | 127 (96-158) |
| `ballistic_shots` alone | 122 (99-145) | 117 (83-156) |
| `flee_rules` (with `ballistic_shots`, which it needs) | 118 (94-142) | 103 (72-140) |
| `landmark_swing` alone | 141 (113-167) | 118 (82-159) |
| All five on | 22 (15-31) | 47 (34-60) |

Not isolated: what inside the beam trial does it (struggles ending on time, so no carve, is Game Design's guess; the computer also no longer fires the old travelling beam).

## Struggle rows before the struggle-balance build

Game Design's rows (`docs/design/wave1-balance-read.md`) read on this build, the baseline for the re-read. Scripted player in slot 0 against Hard, 24 matches a script (`docs/qa/runs/b359275d/wave1/struggle-scripts.md`). Shares are of decided struggles.

| Row | Before | Target after |
| :--- | :--- | :--- |
| B: human timing (3 beats in 4, within 4 ticks, holding), starting behind by up to 0.10 | wins **19.9%** (16 to 25), n=286 | 30 to 60% |
| C: hold only on both sides, equal beams (same stage and tier) | script 261, computer 73 of 334: **78% one way**, none drawn; whoever starts behind wins 0.2% | neither over 60% |
| E: sharp on every beat from slightly behind (up to 0.10) | wins 96.5% (94 to 98); with X held and B tapped, 97.8% | 90% or more |
| E: doing nothing | wins 0.0% | about 0 |
| F: old struggle (switches off), sharp surges / nothing | 99.9% / 0.0% | unchanged |
| D: a charged beam against a small one, released together, neither a fire-back (two scripted pads, 110 struggles; `row-d-pair.md`) | the charged beam **starts ahead in 5.5%** (3 to 11) and wins **22%** (16 to 31) | starts ahead every time; wins 55% or more |
| A: computer against computer, from a level start | too few level starts to judge today (9 to 37 a cell in the main runs) | no slot or fighter over 60% |

The computer's beam in these struggles is nearly always stage 1; the script's is usually 2, so the script starts behind (median start 0.38) for having charged more.

## The Protagonist: who opens the gap and turns his back (flag 5, before the builds)

All five switches on, 96 matches on the main run's own seeds, now counted by fighter and cause (`docs/qa/runs/b359275d/wave1/flag5-by-fighter.md`). The 48 Medium matches replayed the main run's exactly. "Dash, not escaping" is a dash away outside the escape stance: the lure's mark (a beam step-out counts there too).

| | Easy | Medium | Hard |
| :--- | :--- | :--- | :--- |
| PROTAGONIST, seconds a match opening the gap: dash, not escaping / escape | 24.3 / 9.4 | 23.5 / 15.4 | 26.9 / 10.0 |
| PROTAGONIST, seconds with his back turned: from the dash / from escape | 6.2 / 2.2 | 6.2 / 3.8 | 6.3 / 2.1 |
| RIVAL, seconds with his back turned (from escape) | 0.8 | 2.5 | 1.0 |
| PROTAGONIST brink openings from his turned back, a match (share from escape) | 0.50 (100%) | 1.13 (83%) | 0.42 (90%) |
| RIVAL brink openings from his turned back, a match (share from escape) | 0.17 (100%) | 0.63 (100%) | 0.29 (100%) |

**Game Design's guess is half right.** The lure is where most of the Protagonist's turned-back **time** comes from, and the Rival has nothing like it. But the **brink openings** come mostly from the **escape stance** (83 to 100%), which R1 changes, not from the lure (at most 15%). On Medium he had a turned-back brink opening in 24 of his 32 losses.

## Limits

Computer against computer is not a person's play: the combat baseline (`combat-baseline.md`) has a scripted player against Easy and Medium. "Running" is read from positions (free flight away from the rival, past 12.5 body heights); how a spell ends is read over the 3 s after it, and only a melee blow of the runner's own counts as turning to fight.
