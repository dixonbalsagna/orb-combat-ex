# The one-press bench for a Steam Deck (A2 job 6; X-24, X-26)

Performance and Platform, 2026-11-30. Built and self-tested on Windows, and the headless self-test passed on Linux in CI (run 46509842344 on 9c2cce86: success, report-scan 0 findings). **Not yet run on a Deck, or with a drawn screen.** Legal cleared it on conditions (RL-319); the drawn-screen look (`deck-bench-first-look.md`) is still owed before a friend gets it.

## What the friend does

Unpacks `orb-deck-bench` inside the game folder, starts it in Game Mode (through "Add to Steam"), chooses Against the computer, reads the warning, chooses "I understand, start", and sends one file, `orb-bench-result.txt`. About 10 minutes. The words are in `deck/kit/README.txt`.

## How it works, with no change to the game

- The released program ignores a script named on its command line, but reads a settings file, `override.cfg`, beside it (both tried on the Windows release; the Linux self-test in CI passes the same way).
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

## Legal's conditions (RL-319), this kit's part

- **Safety words and how to stop** are in the kit README, word for word from `docs/legal/deck-bench-words.md`. "Don't open the Steam menu" and "Please don't press anything" are gone.
- **Quit never reopens the game.** Before, `run-bench.sh` started it again after Quit. Now the game leaves a mark only when the first run finishes whole, and the second start needs it.
- **Game Mode only** (Legal accepted it): the safety words' way out (Steam button, Exit game) doesn't exist in Desktop Mode. The desktop entry is gone from the kit, so there is one way in.
- **Names as the game shows them:** the warning is on the second screen (after Against the computer) and its button is "I understand, start". The bench's own words say so.
- **The result file holds the same fields.** One status line is new: a STOPPED line if the second start is closed.

## Tested

- `deck/selftest.mjs`: 38 of 38 on an exported Windows release of c590afd7, headless, through the menu, Start, both passes and the second start, then both quit routes (at the warning; from pause, part-way): one start only, and a STOPPED line (`runs/c590afd7/deck-bench/`). It packs and unpacks the kit (three files), starts the launcher as Steam does, and checks the file, the cleanup and that the game is unchanged.
- **The quit cases fail without the fix:** against the old launcher the game starts twice on both routes (`selftest-old-launcher-fails.txt`).
- The quit routes use the game's own Quit and Close the game, called by the self-test. The real button presses, and Steam's Exit game, are rows 8 to 11 of the first look.
- **On Linux:** CI run 46509842344 on 9c2cce86, headless, all 38 checks passed; the scan of the result file found nothing (0 findings).
- **Not tested:** a Deck; a drawn window (the warning screen, the on-screen words, the sync switch, the graphics timings); a real controller; "Add to Steam".

## Build and hand over

`node docs/perf/deck/build-deck-bench.mjs --out <folder>` makes `orb-deck-bench.tar.gz` (text files only; it keeps the executable bit). The Linux self-test runs in CI (`.github/workflows/deck-bench-selftest.yml`). Legal (RL-319): its own download, never inside the testers' package, made from a named commit.
