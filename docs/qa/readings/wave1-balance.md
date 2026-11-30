# Combat overhaul wave 1: balance read with the trial switches off and on (QA, 2026-11-30)

**For:** the EP, ahead of Orb's next trial build. **Answered by Game Design:** `docs/design/wave1-balance-read.md`. **Tree:** main b359275d (the commits after it, up to this run, changed no sim or data).

**How.** The computer plays both fighters at one level, on the game's default planet, set up as the game sets up a match. All five switches off (main as it is) against all five on: `beam_trial`, `grab_charge`, `ballistic_shots`, `flee_rules`, `landmark_swing` (flipped in a scratch copy by `tools/trial-switches.mjs`; every run reads back from the sim which are on). Seeds are the same off and on; half the matches have the fighters in each other's slots. Headless, below normal, three jobs, data folders isolated. The PC was at full load, which changes how long a run takes and not what it plays.

Tools: `qa/godot/wave_read.gd`, tabulated by `qa/wave-read.js`.

## Interim (24 matches a cell)

Full table with every row and interval: `docs/qa/runs/b359275d/wave1/interim-table.md`. **Treat a gap under about 20 points as noise at this size.** The final table replaces it when the blocks are full (96 a cell).

| Measure (off -> on) | Easy | Medium | Hard |
| :--- | :--- | :--- | :--- |
| Match length median, s (band 360 to 480) | 670 -> 671 | 576 -> 569 | 598 -> 665 |
| Reached the 660 s time cap | 71 -> 75% | 21 -> 13% | 33 -> 54% |
| Share of match time running | 7.1 -> 4.8% | 9.9 -> 8.3% | 7.8 -> 7.2% |
| Running spells that get away | 30 -> 20% | 30 -> 25% | 26 -> 24% |
| Grabs a minute | 0.37 -> 0.41 | 1.44 -> 1.25 | 3.25 -> 2.09 |
| Struggles a match | 2.8 -> 3.3 | 5.7 -> 4.4 | 7.5 -> 4.0 |
| Struggles ending on time | 68 -> 87% | 52 -> 92% | 59 -> 95% |
| Struggle won by the side ahead at the start | 57 -> 59% | 63 -> 76% | 76 -> 99% |
| Beams left part-way or dodged, a match | 0.3 -> 6.7 | 0.2 -> 7.5 | 0.1 -> 8.3 |
| Shots reaching a fighter that he dodges | 21 -> 5% | 18 -> 5% | 16 -> 5% |
| Buildings fallen a match | 144 -> 27 | 123 -> 45 | 116 -> 93 |

## What stood out (interim)

1. **Hard struggles are settled before they start:** the side ahead at the start won 91 of 92. Where the two beams' stages differ, the **bigger beam usually loses** (it wins 27% on Hard, 43 to 44% on Easy and Medium).
2. **The computer on the brink runs.** With the flee rules on, 76 to 77% of finisher openings on Easy and Medium (52% on Hard) come from a brink fighter running with his back turned; it is the first opening of 83% of Medium matches. No KO landed on a turned back. The computer was never winded in 72 matches.
3. **Destruction falls** by 60 to 80% on Easy and Medium. Which switch does it is being isolated.
4. **The computer does not sidestep the ballistic shots.** To re-read after Encounter's seeker sidestep lands.
5. **Length is over the band at every level, both ways.** Easy was already 670 s on 2026-11-20 (`cityhold-city-read.md`), so that is not new.

**Not seen:** the computer never reaches for a grab from too far or into a full charge, so those protections do not show against it. The win split by slot and by fighter is too noisy to read at this size.

## Limits

Computer against computer is not a person's play: the combat baseline (`combat-baseline.md`) has a scripted player against Easy and Medium. "Running" is read from positions (free flight away from the rival, past 12.5 body heights); how a spell ends is read over the 3 s after it, and only a melee blow of the runner's own counts as turning to fight.
