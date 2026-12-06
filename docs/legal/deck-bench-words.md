# Steam Deck bench: Legal's words for the kit (RL-319)

2026-11-30. For `docs/perf/deck/kit/`. A screen, not legal advice.

**README.txt, a new section above "Set it up":**

    Safety first
      The game has flashing effects and fast, bright scenes. If you or anyone in your family has
      photosensitive epilepsy, please do not run this.
      You do not have to watch the match. Don't leave it playing where someone else could see it
      without knowing.
      To stop at any time: look away first, then press the Steam button and choose Exit game (or
      pause with the menu button, choose Quit, then Close the game). Stopping is always fine.

**README.txt, step 6, in place of today's first two sentences:**

    6. Put the Deck down and press nothing unless you want to stop. Don't let it sleep.

**README.txt, after "removes that working folder afterwards":**

    If it was stopped hard, a folder whose name starts with "work." may be left. You can delete it.

**On-screen words (ocx_bench.gd):**

- Before Start: `BENCH: choose Against the computer, read the warning, then choose I understand, start (A).` / `Then put the Deck down: it runs about 8 minutes and closes by itself. Close any how-to card first.`
- While running, in place of "Please don't press anything": `BENCH: running. Press nothing unless you want to stop.`

Button names are the game's: the warning is on the screen after **Against the computer**, and its button is **I understand, start** (corrected 2026-11-30; the first draft said "Start").

**The friend runs it in Game Mode only,** so the Steam button can always stop it.

## Addendum (2026-12-06, RL-377): the one-click kit for Orb's own PC (`docs/perf/pending/orb-one-click/`)

Orb's own file for Orb's own PC (and Orb 2's, who reads the warning in part 1 themselves, RL-253 (2)). Never in a testers' package and never given to a friend without a new row (RL-319 (1) and (2) stand). Four word changes; the rest passes.

**1. Stopping comes first (RL-319 (3)).** Wherever the kit says to leave the PC alone, it also says how to stop:

- `kit/README.txt` step 4, first sentence: `Now leave the PC alone unless you want to stop: no keys, no mouse, no pad, until the black window says Done.` and its last sentence: `Don't press anything unless you want to stop (look away, then close the game window with Alt and F4).`
- `kit/run-one-click.ps1`, the part 1 line: `Then leave the PC alone unless you want to stop (look away, then close the game window with Alt and F4): no keys, mouse or pad.`; the part 2 line: `PART 2 of 3: a second start (quick). Leave the PC alone unless you want to stop.`; the part 3 line: `PART 3 of 3: press to picture. The game plays by itself and presses buttons for you. Keep your hands off the pad, keys and mouse unless you want to stop (Alt and F4).`
- On screen (`ocx_bench.gd`, and the swap in `build-one-click.mjs`): `Then leave the PC alone unless you want to stop: it runs about 8 minutes and closes by itself. Close any how-to card first.`

**2. The safety words (RL-319 (3)), in `kit/README.txt` in place of "The game has flashing effects and fast, bright scenes: look away any time.":**

    Safety first
      The game has flashing effects and fast, bright scenes. If you or anyone in your family has
      photosensitive epilepsy, please do not run this.
      You do not have to watch. Don't leave it playing where someone else could see it without
      knowing. Part 3 starts a match by itself and does not show the warning again: you read it in part 1.
      To stop at any time: look away first, then close the game window (Alt and F4). Stopping is
      always fine, and nothing starts again.

**3. Part 3 starts its match without the warning (the probe calls `start_match`).** That is acceptable only because the person has just read the warning and chosen **I understand, start** in part 1 of the same run, and the script starts part 3 only after parts 1 and 2 both finished (as read: `run-one-click.ps1` checks the first run's finish mark and the second start's heading). It is a script in the kit's own work folder; nothing changes in the game (RL-279 (2) stands: no switch that skips the notice is added to the game, and the kit's scripts never reach a package a person receives). Closing the window in any part must stop the run: as read, part 1 stopped early writes no finish mark and part 2 stopped early writes no heading, so nothing later starts. Read from the scripts, not run with a window.

**4. The result file.** The new lines pass: `build:`, `day:`, `system:`, `display:`, `processor:`, `graphics:`, `frame pace:`, `how:`, and the per-action counts and times. `day:` is the day of the run, in this header only; RL-336's "never a clock time or date" is about the match time and stands. Conditions: the file is Orb's own, sent to the EP privately; the raw file stays out of the repository (the git-ignored homework folder is right); figures that are published say "a Windows desktop PC" and name no processor or graphics model; no new line, and no change to the `(debug: ...)` lines (state numbers only), without coming back to Legal. It is no flash reading and meets no gate.
