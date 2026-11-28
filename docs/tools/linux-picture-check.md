# The picture check beside a desktop reading (design; Tools, 2026-11-28; Legal RL-298 condition 3)

**Not built.** It depends on a ruling (below) and on a recording of a real match, which does not exist yet.

## What it must catch

A reading taken from a program that draws less than players see reads too low. The ruling: the same scenes drawn as on the Windows or browser build of that commit; **a missing building or effect voids the reading.**

## What has to be settled first

The testers' program waits at its flashing warning until the button is pressed; no command-line word skips it in a locked build. The first trial recorded 1,515 copies of the warning and the analyser reported no failure (void; the kit and the trial now refuse a recording that does not move). So a match can only be recorded if **the recording script presses "I understand, start" on the hidden screen**, as a person would. Nobody can see that screen. The team's first-run tool has a standing rule that its script never presses through the warning (there, a person is looking). **Legal and the EP rule.** The match after it is Player 1 left idle against the computer: the menus have no computer-against-computer mode.

## Design

1. **The reference is the same match, replayed.** Near the end of the recording the script presses the game's own report key, so the program writes its match file (seed, setup and every input). The browser build of the same commit replays that file on this PC's graphics card with the existing clip kit (`node tools/clips/make.mjs --from-match <file>`), which already says whether the replay is the match that was played (equal checkpoints). Same simulation, same moments, a reference drawn by hardware.
2. **Line the two up.** The recording has loading and menu frames before the match. Find the one offset between frame number and match tick by testing offsets on a few frames spread over the match; a good match gives one clear best offset, and no clear offset is itself a failure.
3. **Compare what is there, not pixels.** At every second of the match, both pictures are shrunk to 64 by 36 and compared tile by tile. Different renderers differ a little everywhere; a missing building, effect or crater differs a lot in one region and stays so. Report, per sampled second, the share of tiles beyond a threshold, and keep the pictures of the worst three **on this PC only** to look at.
4. **Calibrate before trusting it.** Negative control: the same browser build captured twice (must pass). Positive control: a build with buildings switched off, and one with the beam's effect off (each must fail). The thresholds are set from these, and written down with the tool.
5. **The verdict** is "drawn the same", "DIFFERS (reading void)" or "could not compare". Only the first lets a reading stand.

## What it will not see

A small effect lost in one tile for a few frames; anything that is also missing from the reference build; a difference of timing shorter than the one-second sampling. The sampling can be tightened around the analyser's worst second, which is where it matters.

## Open

- Whether the report key saves in the testers' build on a hidden screen, with no panel left open (to verify on the first run).
- The recording's size is the engine's movie size (1152 by 648 in the first trial, whatever size the window is asked for); the reference is captured at the same size. Whether that size serves the reading is Legal's.
- Menu and loading frames are part of what a player sees; whether the reading includes them is Camera's and Legal's call.
