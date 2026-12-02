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

Two lines were added on 2026-12-01 (Legal RL-336): when each pass's slowest second began, as a time inside the match (`slowest second began at match time M:SS`), and, at each start, whether the bench's own cache folder held anything (`bench shader cache folder empty at the start: yes/no`; the launcher looks only inside its work folder). **Neither is proof of a cold start, and neither is published as one.**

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

## Research's seven questions (2026-12-01)

Research's `docs/research/deck-first-look-read.md` asked these of the kit. The kit's own text (`deck/kit/README.txt`) is unchanged: its words are Legal's (RL-319). The answers go into Orb's checklist (`deck-bench-first-look.md`), which is not the result file; a change to the result file is parked (`pending/deck-bench-state/`) and goes to Legal through the EP.

| # | Answer |
| --: | :-- |
| 1 | **Record the state.** Done by hand, not by the bench: the checklist now has a "Write down first" block (which Deck, SteamOS version, charger or battery, frame limit and refresh rate, power limit changed, just used). The program can't read most of these reliably, and writing them in the file would be a new field for Legal. |
| 2 | **Spread first.** The checklist asks for run 1 twice, the files kept apart. **I can't read the spread on Orb's PC**: the bench's frame times mean something only with a window, and Performance runs Godot headless only (the machine's rule). The kit is a shell script for the Linux program, so a Windows PC would need a launcher that isn't built. The spread therefore comes from the Deck's own two files. |
| 3 | **The worst stretch.** The file has the slowest whole second but not when. A line for when it began is parked (needs Legal); it says which stretch, not what was on screen. |
| 4 | **The cold start.** Godot's own shader cache is in the OS cache folder, which `run-bench.sh` points at the bench's folder (measured on Windows in `desktop-boot-2026-10-27.md`: `%APPDATA%\Godot\shader_cache`; Linux is by Godot's rule, **not checked on a Linux machine**). The graphics driver's cache is separate (Mesa: `$MESA_SHADER_CACHE_DIR`, else under `$XDG_CACHE_HOME`) and Steam may set the variable, so the first start may not be cold for it. A script patch is parked; the first Deck run is its test. **Correction to Research's note:** Steam's shader pre-caching was introduced for OpenGL and Vulkan games (2017), not Vulkan only. It serves what Valve has gathered for an app; nothing exists for a non-Steam shortcut, so the bench's first start is cold either way. A released game's position is not established. |
| 5 | **What a PC run is worth.** In the checklist: a Linux PC run checks rows 1 to 9 and is not a Deck reading. |
| 6 | **Default layout.** In the checklist: leave the layout Steam gives the shortcut as it is. |
| 7 | **Docked play** is left out and the checklist says so. |

The three Deck facts Research flagged from memory, checked on 2026-12-01 by web search:

- **Text size:** Valve's Steamworks compatibility page sets 9 pixels as the minimum character height at 1280x800 and recommends 12. Confirmed (UI's and Accessibility's row, not the bench's).
- **The two screens:** the first model is 7 inch, 1280x800, up to 60 Hz; the OLED model is 7.4 inch, 1280x800, up to 90 Hz. Confirmed. The refresh rate is a ceiling the game-refresh setting can lower, so the checklist asks for it.
- **"One review found no throttling":** **not confirmed.** The reviews I could reach compare heat and fan noise (the OLED runs cooler) and the power limit setting (3 to 15 W) sets how much sustained performance is held back. I found no sustained-clock test for this game's kind of load. Treat "settings matter more than warmth" as unproven; the checklist asks for the power limit and the charger.
