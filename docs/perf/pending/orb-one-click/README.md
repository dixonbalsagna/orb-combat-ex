# A one-click test for Orb's PC (park)

Performance and Platform, 2026-12-06, for the EP (A2: A-CONTROLS-08, carried A-PERF-04 and A-PERF-06). **Built and self-tested headless; never run with a window.** Nothing here is in the game: it is a folder Orb starts once, on their own PC, and one file comes back.

## What it gives

The two things no headless run can: a **drawn** reading (the frame drawn after a press, and the frame times with the graphics card) from **Orb's own PC and program**, and the loading times from the program's own start.

1. Loading and a seeded computer-against-computer match with frame times: the Deck bench's game half (`../../deck/kit/ocx_bench.gd`, Legal RL-319 and RL-336), unchanged but for one on-screen line (below). Orb presses Start once.
2. A second start, for a later start's loading time.
3. The press-to-picture probe (`../../latency/ocx_latency.gd`) with a window: it gives the game a pad's guard (LB), dash (LT), strike (right stick flick) and light attack (X) by itself, and now also times each to the frame **drawn and submitted** (`frame_post_draw`). Not the display's own refresh or the panel (only a camera sees those).

Output: **one file**, `orb-one-click-result.txt`, beside the kit: part 1 and 2 (loading and frames) then part 3 (press to picture).

## Files

`kit/` is what goes in Orb's homework (text only: no game): `RUN-ME.cmd`, `run-one-click.ps1`, `README.txt` (plain words), `ocx_bench.gd`, `ocx_latency.gd`. `build-one-click.mjs` writes the two script copies from where they live (`--check` says whether they are stale); `selftest-one-click.mjs` runs the kit headless.

## How it works, with no change to the game

Like the Deck kit: a hard link (or a copy) of the program goes in a work folder made beside the kit; an `override.cfg` there loads the two scripts as autoloads (each removes itself without its own command-line flag); the game's data folders (`APPDATA`, `LOCALAPPDATA`) are pointed at the work folder for the three starts, so Orb's settings, saves and caches are not read or written; the work folder is removed at the end. Nothing is sent. It stops by itself after 30 minutes at the longest.

## Tried

- **Self-test, headless**, on the owner build of c6358d02 (all 13 trial rows on): the script ran all three parts through `tools/godot-run.sh`, the file has both parts, no path in it, the work folder is gone, the program's hash unchanged, the kit's folder name has a space (10 of 10 checks). `node selftest-one-click.mjs --game <exe> --work <new scratch folder>`.
- **Found and fixed in it:** the face press of the probe was the south button, which is "context" and attacks nothing (0 of 4 gave a change); it is now the light attack (west), and answers on tick 1.
- **Not tried:** any window. So the drawn lines, the Start press through the menu, the "leave it alone" parts, and `frame_post_draw` on a real driver have never run. The first real run is Orb's; a failure there is a finding, not a surprise.

## For Legal (any new result line goes through Legal first, EP 2026-12-06)

Part 1 and 2 are the Deck bench's file as RL-319 and RL-336 cleared it (the same lines; "steam deck: not reported" stays). **New:** part 3, all of it, and the heading lines of the merged file:

- `build:`, `day:`, `system:` (OS name and version), `display:` (the display server's name), `processor:` (name, threads), `graphics:` (adapter name, rendering method), `frame pace:` (60 a second), `how:` (what is pressed, how many presses, seed).
- Per action (guard, dash, strike, face): how many presses had a change; ticks to the first answer (min / median / max); and, in milliseconds as mean / median / 95th / worst, the press to the game's input handling, to the first changed tick, to that tick's frame handed on, to that frame drawn and submitted, and to the game's own press mark.
- No names, accounts, folder paths or serials; the self-test checks for drive letters and user folders. It is Orb's own file from Orb's own PC and program, sent to the EP, never in a testers' package.

**Words on screen** (seen by the EP first): the bench's one instruction line read "...choose I understand, start (A). Then put the Deck down: ..."; for this kit it reads "...choose I understand, start. Then leave the PC alone: ...". `build-one-click.mjs` makes that one swap and nothing else. The folder's `README.txt` and the black window's lines are new plain words.

## Legal RL-377 (2026-12-06): passes with four word changes, applied

1. Every "leave the PC alone" line also says how to stop (README step 4 twice, the script's three lines, the on-screen bench line and its swap in `build-one-click.mjs`). 2. The README has RL-319's "Safety first" block (Alt and F4 to stop) and says part 3 starts a match by itself without showing the warning again. 3. The script starts part 3 only after part 1's finish mark and the second start's heading both exist (the mark was added to the check). 4. **The result file is Orb's own, sent privately; the raw file stays out of the repository; published figures say "a Windows desktop PC"** and name no processor or graphics model; no new line and no change to the debug lines without going back to Legal. Words: `docs/legal/deck-bench-words.md`, addendum RL-377.

## What the reading will answer

- **A-CONTROLS-08:** the drawn half of press to picture on the program Orb plays: median and 95th for guard, dash, strike and the light attack, to the frame drawn, against Controls' 50 ms to the first visible reaction (before the display).
- **A-PERF-04:** frame times of the program with the graphics card, as played and uncapped, with the build's id.
- **A-PERF-06:** launch to menu (first start and a later one), Start to match loaded, Start to control.

## Limits

One PC, one match (seed 12345), one run unless Orb repeats it (repeat it twice at a quiet time for a spread). Quality is whatever the game picks. The probe sets the frame pace to 60 a second, so a 144 Hz screen is not what the "frame pace" line stands in for; the screen's size and refresh are in part 1's file. Pad presses are made by the probe: a real pad moved during part 3 would spoil it (the README says so).
