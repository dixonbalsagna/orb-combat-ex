# The picture check beside a desktop reading (design; Tools, 2026-11-28; Legal RL-298 condition 3)

**Not built.** It needs a recording of a real match run through on real Linux, which does not exist yet.

## What it must catch

A reading taken from a program that draws less than players see reads too low. The ruling: the same scenes drawn as on the Windows or browser build of that commit; **a missing building or effect voids the reading.**

## How a match gets recorded (ruled: RL-302, RL-303)

The testers' program waits at its flashing warning until the button is pressed; no command-line word skips it in a locked build. The first trial recorded 1,515 copies of the warning and the analyser reported no failure (void; recordings that do not move are now refused). Legal ruled the script may press the button **on a hidden screen it sets up itself, and nowhere else**, with ordinary key presses and no change to the program. A method trial may have an idle Player 1; **a counted reading needs both fighters computer-driven** (the Y key in a match), at least three matches to their end cards, and a beam, a clash or struggle, a signature, a building coming down and a knockout between them, shown from the match files.

## Design

1. **The reference is the same match, replayed.** At the match's end card the script chooses "Save this match" (the one place the program saves it; nothing saves by itself), so the program writes its match file (seed, setup, every input and the hand-over to the computer). The browser build of the same commit replays that file on this PC's graphics card with the existing clip kit (`node tools/clips/make.mjs --from-match <file>`), which already says whether the replay is the match that was played (equal checkpoints). Same simulation, same moments, a reference drawn by hardware.
2. **Line the two up.** The recording has loading and menu frames before the match. Find the one offset between frame number and match tick by testing offsets on a few frames spread over the match; a good match gives one clear best offset, and no clear offset is itself a failure.
3. **Compare what is there, not pixels.** At every second of the match, both pictures are shrunk to 64 by 36 and compared tile by tile. Different renderers differ a little everywhere; a missing building, effect or crater differs a lot in one region and stays so. Report, per sampled second, the share of tiles beyond a threshold, and keep the pictures of the worst three **on this PC only** to look at.
4. **Calibrate before trusting it.** Negative control: the same browser build captured twice (must pass). Positive control: a build with buildings switched off, and one with the beam's effect off (each must fail). The thresholds are set from these, and written down with the tool.
5. **The verdict** is "drawn the same", "DIFFERS (reading void)" or "could not compare". Only the first lets a reading stand.

## What it will not see

A small effect lost in one tile for a few frames; anything that is also missing from the reference build; a difference of timing shorter than the one-second sampling. The sampling can be tightened around the analyser's worst second, which is where it matters.

## Open

- How the script knows from outside that the end card is up (the pictures stop moving much; to be tried), before it presses Down and Enter for "Save this match".
- Ruled (RL-303): 1152 by 648 is accepted and recorded, and the whole recording from the warning on is read, menus and loading included.
