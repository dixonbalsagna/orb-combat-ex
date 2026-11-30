# The one-press bench for a Steam Deck (A2 job 6; X-24, X-26)

Performance and Platform, 2026-11-30. Built and self-tested on Windows. **Not yet run on Linux or on a Deck.**

## What the friend does

Unpacks `orb-deck-bench` inside the game folder, starts it (Game Mode through "Add to Steam", or a double-click in Desktop Mode), reads the warning, presses Start with A, and sends one file, `orb-bench-result.txt`. About 10 minutes. The words are in `deck/kit/README.txt`.

## How it works, with no change to the game

- The released program ignores a script named on its command line, but reads a settings file, `override.cfg`, beside it (both tried on the Windows release; Linux is expected to match and is what the CI job proves).
- The kit links a copy of the installed program into a work folder of its own, with an `override.cfg` that loads `ocx_bench.gd`. The installed game, the player's settings and saves are not touched; the work folder is removed.
- The script reads the game through the nodes it already has. **It presses nothing on the warning screen:** the person does. It auto-presses only headless, in the self-test, where nothing is drawn.
- It ends by itself, also when something holds the match (30-minute limit, and a `STOPPED` line saying where).
- From the old-PC kit it takes the one-file result, the privacy rules and the fixed processor job. That kit's Windows batch and browser page can't run on a Deck.

## What the file holds

Build, day, system, processor, graphics and screen; loading times (first start and a later start: launch to menu, Start to loaded, Start to control, a new match); then a seeded computer-against-computer match (seed 12345) twice: as played (up to 5 minutes), and its first 2 minutes with screen sync off. Frame times, share of slow frames, slowest second, game speed, quality levels. No names, accounts or paths; about 2.5 KB.

## Can "30 held, 40 as the aim" be judged from it?

**Yes for 30, mostly yes for 40,** from one Deck and one match.

| Question | Read from | Rule written in the file (provisional, EP 2026-11-30; ADR 0013 sets the real minimum before launch) |
| :-- | :-- | :-- |
| 30 held | the as-played pass | at most 1 frame in 100 over 34 ms, no whole second under 29 frames, game speed 0.97 or more |
| 40 within reach | the uncapped pass | 99 frames in 100 cost 25.5 ms or less |

- **40 can come out "can't tell":** if the Deck keeps screen sync on despite being asked (Game Mode may), a frame costing 17 to 33 ms can't be sized. The file says so. A pass still counts as YES.
- **Limits:** one match, computer against computer, one screen, so no two-player split and no human pad play. Quality is whatever the game picks. A frame limit set in the Deck's own menu would cap both passes.
- **Loading:** the program's file is likely already in the Deck's memory, and the first start has an empty data folder. "Start to control" includes the opening scene.

## Tested

- `deck/selftest.mjs`: 27 of 27 on an exported Windows release of 2b7047d5, headless, through the menu, Start, both passes and the second start (`runs/2b7047d5/deck-bench/selftest-windows.txt`). It packs and unpacks the kit, runs the desktop entry's own command, and checks the file, the cleanup and that the game is unchanged.
- **Not tested:** Linux itself; a drawn window (the warning screen, the on-screen words, the sync switch, the graphics timings); a real controller; "Add to Steam" and the desktop entry on KDE.

## Build and hand over

`node docs/perf/deck/build-deck-bench.mjs --out <folder>` makes `orb-deck-bench.tar.gz` (text files only; it keeps the executable bit). The Linux CI job for the self-test is parked at `pending/deck-bench/deck-bench-selftest.yml`.
