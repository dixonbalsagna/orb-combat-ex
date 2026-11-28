# The picture check beside a desktop reading (design; Tools, 2026-11-28; Legal RL-298 condition 3)

**Designed, not built.** The recording method now works on real Linux: the third trial (run 46170702239) waited out the loading, pressed past the warning and recorded 1,505 frames of a moving match.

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

## Building it

| Step | What is made | Uses what already exists |
|---|---|---|
| 1. Reference build | a web export of the package's commit with the testers' own edits (lock, testers' menu), plus a replay driver and the capture hook, **in a scratch copy only** | `tools/clips/trial-web.mjs` (scratch export), the preview's replay patch (`tools/preview/switches.mjs`, `blackbox.mjs`) |
| 2. Reference pictures | the match file replayed in it, one picture each second of play at 1152 by 648, Reduce flashing on; the replay's checkpoints must all match, else "could not compare" | the clip kit's capture (`tools/clips/make.mjs` from a match), Tools' browser launcher |
| 3. Recording pictures | the same seconds out of the recorded frames. Frame = start + tick; the start is searched around `matchFrom` on twelve seconds spread over the match, and must be clearly best | `clip.json` of the reading |
| 4. Compare and verdict | `tools/flash/picture-check.mjs`: both at 64 by 36, tile by tile; a second differs when a connected patch of tiles differs beyond the threshold; the worst three pairs kept on this PC | the PNG reader in `tools/flash/wcag.js`, `motion.mjs`'s shrinking |
| 5. Controls | must pass: two captures of the reference. Must fail: a reference with buildings hidden, one with the beam's effect off (scratch edits), and a recording with a building-sized block painted out. A self-test in CI holds the compare itself on made pictures | |

**One thing that cannot be done early:** setting the threshold between a browser's graphics-card drawing and the program's software drawing needs real desktop frames kept on this PC. The online runs keep none (RL-262), so the final threshold is set on the first local recording (WSL or the stick), with the controls above; until then the verdict says "not calibrated".

**Size of the job:** about one working session of Tools' time, no installs and nothing downloaded. A ten-minute match gives about 600 reference pictures; replaying it in a browser takes some tens of minutes, at below-normal priority.

## Open

- The end card is found without reading the picture: Down and Enter are tried every few seconds (they do nothing during a computer match) until "Save this match" writes its file. Proven with no window; **not yet on real Linux** (the trial's `counted-one` mode).
- Ruled (RL-303): 1152 by 648 is accepted and recorded, and the whole recording from the warning on is read, menus and loading included.
