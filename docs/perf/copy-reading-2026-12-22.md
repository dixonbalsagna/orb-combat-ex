# The copy of 03c08c13e against 790c2477: frame times and the pause-menu quit (2026-12-22)

Performance and Platform, at the EP's request. **The new copy is no slower than the one Orb has, and quitting from the pause menu closes it cleanly (exit 0). Neither copy held 60 frames a second in this scene.**

## Frame times

Two-player Pile-On near a town (the network's setup: planet 7, seed 77), both seats pressed by the bot, 120 s of match, 1280x720, sound mixed but muted, at most 60 a second. The two built programs, unchanged, run old, new, new, old, with the line held for this session (05:32 to 05:43; the first run began beside two imports still finishing).

| | 790c2477 | 03c08c13e |
| :-- | --: | --: |
| Frame, median ms | 19.0, 19.7 | 18.2, 18.0 |
| Frame, p95 ms | 33.1, 35.0 | 31.4, 31.7 |
| Frames over 33 ms | 4.6%, 6.5% | 3.3%, 3.6% |
| Frames a second, average | 48.0, 46.1 | 49.8, 50.3 |
| View update, median ms | 10.4, 11.1 | 10.5, 10.5 |
| Sim tick, median ms | 1.52, 1.51 | 1.47, 1.44 |
| As a house falls (worst of 3 frames), median ms | 34, 46 | 31, 35 |

Two figures a cell are the two runs. All four ended with exit 0. Numbers: [runs/03c08c13e/copy-reading/summary.txt](runs/03c08c13e/copy-reading/summary.txt).

## Quit from the pause menu

On 03c08c13e: a Pile-On, 25 s of play, Escape, Left, Enter. The program closed itself, exit 0, real sound.

## Read it with this

- **"No slower", not "faster".** The two builds play different matches: the old one felled more houses (29 and 35 against 22 and 27).
- **Rendering's opening of houses ahead of a fast body is not measured.** Only 12 and 8 frames of the new runs had a body over 2,000 units a second.
- **The sizes are not a budget reading.** One screen for both seats (a LAN pair draws one view each), a hidden window, and the program at below-normal priority.
- **60 is still worth its own reading.** The median frame is over 16.7 ms in both builds, and the view update is the largest part of it.
- **Quitting after hosting a match is untested** ([the park](pending/host-quit-ci/README.md)).

## Run it again

[tools/copy-reading](tools/copy-reading/): put `frame_driver.gd` and `tools/pileon-chase/chase_pad.gd` in one scratch folder, unzip the copy elsewhere in scratch, name the driver in an `override.cfg` beside the program (`[autoload]`, `OcxFrames="*<path>/frame_driver.gd"`), then, with `ORB_RUN_DATA` on a scratch folder:

    node tools/machine/window-guard.mjs --limit 900 -- --program <exe> -- --bench --out=<csv>
    python -I docs/perf/tools/copy-reading/read.py <csv> ...

The quit is `tools/quit_driver.gd` the same way, with `--bench --quit-mode=pause --quit-log=<file>`. A window run's limit counts its wait in the line, so ask to go first before a set of them.
