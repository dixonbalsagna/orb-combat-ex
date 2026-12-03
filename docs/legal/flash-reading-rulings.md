# How G4 reads flashes: motion, patterns and second analysers

Legal, 2026-12-01 (RL-327 to RL-330). A screen, not legal or medical advice. Evidence: `docs/research/flash-standards-read.md`. Legal also read ITU-R BT.1702-3 (its text), W3C's Understanding page for WCAG 2.3.1, and the IRIS licence file.

**Today nothing changes for flashes.** G4 uses the current analyser and limits (RL-318) and stays red. One requirement is added: a pattern read (section 3).

## 1. Not accepted: a flash as an area whose average brightness crosses the line

Neither text defines a flash as an average. Averaging would miss two real hazards:

- **Counter-phase.** One half of a window brightens as the other darkens. The average stays still. A large checkerboard or stripes reversing in contrast reads as zero. This is the fault the analyser was repaired for (G5).
- **Dilution.** WCAG's limit is a quarter of the window flashing. If that quarter changes by 0.20 and the rest is still, the average moves 0.05 and reads as nothing. Only a change of 0.40 or more would register.

## 2. Allowed to be built: setting aside smooth one-direction motion

The per-pixel count stays. A pixel's change may be set aside only when smooth movement of the picture explains it.

**Why.** ITU exempts patterns that "obviously flow smoothly" in one direction. That sentence is in an informative attachment about patterns, "used by some administrations". Applying it to the flash count is Legal's inference: if motion alone counted as flashing, the exemption would be empty. Secondary summaries of work with photosensitive patients put drifting gratings well below vibrating ones as a trigger. Legal did not read the original studies.

**All of these, or the change counts as it does now:**

1. **The motion explains it.** The pixel's new value matches the earlier frame moved along the measured motion, to well within 0.10. Whatever is left over counts. Anything appearing, vanishing, brightening or darkening therefore counts (blasts, flashes, panes, cut-ins, interface).
2. **One direction, steadily,** for the whole counting window (one second, or two for the two-second reading). A reversal, shake, sway or back-and-forth sets nothing aside. So do layers moving opposite ways inside one measured window. A steady zoom in or a steady zoom out is allowed.
3. **Slow against the pattern.** From one frame to the next the picture moves less than a quarter of the pattern's repeat. This margin is Legal's own caution, not from either text. At half the repeat the stripes reverse. A quarter at 60 frames a second is 15 alternations a second at each point.
4. **When in doubt it counts.** If the tool cannot tell the direction or the step, nothing is set aside.
5. **Red is never set aside.**

**One doubtful frame spoils the whole window** (RL-331): every counting window that holds it sets nothing aside for that area.

**Where this stands (RL-331, 1 December):** built by Tools and reported to change nothing on six game clips. Not adopted for any gate.

The limits do not change: 2.5 primary; 3 for the area-15% and two-second readings; no red.

**Research's example** (8 px a frame on a 24 px repeat, a third of the repeat) still counts under condition 3. Tools reports how much of each failing clip falls on each side of that line. Legal looks again with that evidence.

**Self-tests, each shown failing first where it can:**

| Case | Must read |
| :--- | :--- |
| Facade panning one way, under a quarter of the repeat | set aside |
| The same facade reversing or shaking | counts, fails |
| Large checkerboard or stripes reversing in contrast, still camera | fails |
| Stripes stepping half their repeat a frame | counts, fails |
| Whole frame flashing at 4 Hz on top of a pan | 4 |
| A quarter of a window changing by 0.20 at 4 Hz, on top of a pan | counts, fails |
| A light blinking while it moves with the picture | counts |
| A panel opening and closing during a pan | counts |
| Every existing self-test | unchanged |

**Before it counts for any gate:** the self-tests pass; every clip prints the old reading beside the new one, with the share set aside; Legal has read both and ruled in a new row. The nightly and the release record keep the old reading until then.

**Also:** the sentence saying the broadcast method follows a swing "from one direction reversal to the next with no time limit" (`docs/tools/flash-check.md`, and the comment at the top of `tools/flash/wcag.js`) is not in BT.1702-3. Remove it. The two-second reading stays as our own sensitivity check.

### 2a. Scenery sweeping past as the camera follows (RL-373, 3 December)

**The question:** is counting a whole scene scrolling past what the standard means by flashing?

**The standard does not say, either way.** WCAG 2.3.1 and BT.1702-3 define a flash as a pair of opposing changes in luminance and name no cause. Neither mentions motion, scrolling or a camera in that definition, and neither exempts them. BT.1702-3 says fast cuts are provocative "if they result in areas of the screen that flash": what counts there is what the screen does. So our count is a cautious reading of a text that is silent. It is not shown to be a mistake, and nothing says moving scenery is exempt.

**The one smooth-motion exemption is narrower than the question.** It is in BT.1702-3's informative attachment, "used by some administrations", and it is about patterns: more than five light and dark pairs of stripes. Broad bands of five pairs or fewer are not a pattern under it. The exemption does not reach them and the pattern read would not test them, so setting them aside would leave them tested by nothing.

**So:** work on the scenery. The analyser, the limits and the gate do not change. The set-aside in section 2 stays the only allowance, not adopted. Its basis is weakest for broad bands: if it ever changes a reading on such a stretch, Legal rules again before it counts.

**Two checks that may inform, and change no gate by themselves:**

- Tools runs `--set-aside` on rushcity 641-699 and 900-1001 and reports the share explained and why the rest counted. The six clips it was tried on are not named in anything Legal read.
- A second analyser on one F window (IRIS, section 4; it still needs Orb's yes), with its known answers beside it.

**Also ours, not the text's:** how we add up pixels that turn on consecutive frames into one area. Neither text gives a method for a moving edge.

## 3. Added now: the pattern read (RL-328)

Our analyser cannot see a pattern hazard. From now a candidate's G4 record also needs this, using the numbers in ITU's attachment.

A frame fails when it holds **more than five light and dark pairs** of clear stripes (rows of windows count), at the flash contrast (0.10, the darker below 0.80), and either:

- the stripes are **still** and cover more than **40%** of the screen; or
- they **change direction, oscillate, flash or reverse** and cover more than **25%**.

Stripes that flow smoothly one way are exempt.

**Until a tool does it:** Tools gives Legal stills of every stretch in the candidate's G4 clips where rows or stripes fill a large part of the screen, in both modes, and says which way each is moving. Legal reads them and records the result with G4.

## 4. Second analysers (RL-329, RL-330)

**IRIS (Electronic Arts): licence cleared.** BSD-3-Clause, read from the repository. The release `iris-1.1.0-windows-app.zip` (11,914,377 bytes, from `github.com/electronicarts/IRIS/releases`) needs no build.

- Downloading and running it needs Orb's yes first. This ruling is not that yes.
- A local tool only. Never committed, shipped or copied into our code (if copying is ever wanted, ask Legal first: the notice would have to travel with it).
- No use of EA's or IRIS's name in public text. EA says it does not certify compliance; we say no such thing either.
- Our own recorded frames only, on this PC, in a scratch folder. No upload. If it or Windows asks for network access or shows a warning, stop and tell the EP.
- Input is lossless, 60 frames a second, every frame.
- The record holds the version, the zip's checksum, the settings file and the command. First run on its default settings, with pattern detection on.

**Run the known answers beside the clips:** the facade panning and shaking; a counter-phase checkerboard; the whole frame at 4 Hz; a single window-sized flash (a ninth of the screen). IRIS may use a whole-screen area or an average. Its pass on a game clip is evidence only for the hazards its known answers show it catches.

**Clips:** the four failing ones the EP names, one passing control, and one failing clip whose cause is a real flash (a beam with a cut-in).

**PEAT: no.** Its terms forbid assessing material produced commercially for the gaming industry. Do not download it.

**Harding: worth a price enquiry before a public or store release,** not for the private friends' test. Its maker says it covers games and offers online testing; no price is published. Spending and sending the enquiry are Orb's.
