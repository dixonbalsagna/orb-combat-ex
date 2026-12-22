# The second copy, 0783d710b, against 03c08c13e: frame times, open houses, meeting beams, load and quit (2026-12-22)

Performance and Platform, at the EP's request. **The second copy is no slower than the first, and quitting from the pause menu closes it cleanly (exit 0). Houses drawn open and two meeting beams cost nothing I could measure.** Neither copy holds 60 frames a second in this scene, as before.

## Frame times

The same scene and method as [the first copy's reading](copy-reading-2026-12-22.md): two-player Pile-On near a town (planet 7, seed 77), both seats pressed by the bot, 120 s of match, 1280x720, sound mixed but muted, at most 60 a second. The two built programs, unchanged, with the line held for this session from 09:35.

| | 03c08c13e | 0783d710b |
| :-- | --: | --: |
| Frame, median ms | 18.1 | 18.0, 18.2 |
| Frame, p95 ms | 30.2 | 30.1, 29.7 |
| Frames over 33 ms | 2.7% | 2.4%, 2.4% |
| Frames a second, average | 50.9 | 50.7, 50.8 |
| View update, median ms | 10.3 | 10.5, 10.5 |
| Sim tick, median ms | 1.43 | 1.40, 1.45 |
| As a house falls (worst of 3 frames), median ms | 29 | 36, 32 |

- **One run of 03c08c13e is set aside** (21.3 ms median, 35.3 p95, 43.7 frames a second). It started while World's `horde_check` was still running, which ended about 15 s into its match, and it was slow from start to end. That overlap does not explain all of it; I do not know what else was on the PC.
- The house-fall row rests on 13 and 19 falls a run. It is too thin to call the new copy slower or faster there.
- The two copies hold the same sim and data, but the matches still differed (23 to 38 houses down): the bot's presses are set once a drawn frame, so a slow frame changes what is pressed.
- All runs: guard exit 0, program exit 0, no script error in the program's log, and Orb's game did not start during any of them.

## What is new in the look

- **Houses drawn open.** In each run, the frames with at least one house open (up to 13 at once) against the frames with none: view update median 10.1 to 11.1 ms against 10.4 to 10.5 ms. No difference beyond the runs' own spread.
- **Two beams meeting.** None met in these matches. So after each match the sim was held and the same still picture drawn without and then with a meeting, 180 frames each: view update median 12.2 against 11.9 ms and 13.7 against 14.5 ms on the new copy, 13.1 against 12.7 and 12.9 against 13.1 on the old. No difference beyond the spread. This is a posed meeting, not the few ticks at its start where the new code keeps the two beams lit.

## Load

Milliseconds from engine start to a menu ready to take a press, then from asking for the match to its first built frame.

| | 03c08c13e | 0783d710b |
| :-- | --: | --: |
| First start, empty data folder | 41.3 s (shared with `horde_check`) | 38.9 s |
| Later starts | 16.7, 18.6, 17.2 s | 16.6, 17.4, 18.6 s |
| Match built | 2.0 to 2.3 s | 2.0 to 2.4 s |

The runs are on a hidden desktop at below-normal priority, so compare these two columns. Do not read them as what a player waits.

## The pause-menu quit

On 0783d710b, by keys (`quit_driver.gd`, mode `pause`): a Pile-On started, 25 s of play, the pause card, quit. Program exit 0 with real sound.

## Not done

Hosting and quitting (no hosting on this PC), the open-ahead with a body over 2,000 units a second (still too few such frames: 14 to 81 a run), and anything in a visible window at normal priority.

## Method

[tools/copy-reading/](tools/copy-reading/): `frame_driver.gd` (an autoload named by an `override.cfg` beside a scratch copy of the program, with `chase_pad.gd` from `tools/pileon-chase` beside it) and `read.py`. Windows only through `tools/machine/window-guard.mjs`. One trap: run headless, the built program with this autoload printed compile errors and never reached the menu, while in a window it printed none; the cause is not known. Numbers: [runs/0783d710b/copy-reading/summary.txt](runs/0783d710b/copy-reading/summary.txt).
