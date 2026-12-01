# Linux program, one whole match recorded and read on the online build machine

**This is not the G21 reading and clears nothing.** A runner does not count (RL-299). It built its own package from a commit; it is not the package friends get.

Tools, 2026-12-01. Run **46648525387** (`linux-reading.yml`, mode counted-one) on commit **3c783a0f**, finished successfully. Numbers only: no frame, clip or program was kept. Taken from the run's log.

## What was run

- A Linux release export made as the testers' package is made: Reduce flashing locked on, testers' menu, the route check passed. Archive sha256 `2dd3c304fffdebd6669fef817dbbe759b4b6ef65e2cffe34a292f218f1b10b88`.
- Its own headless test: `7ea3b9f66aad7366` at tick 2400, the same as the build's.
- Drawn by software (Mesa llvmpipe) on a hidden screen of 1280 by 800. The script's own line says "a Linux live system"; it was an online build machine.
- Program file unchanged, no skip word. A settings file beside the script's own copy set the recording size (RL-326): `[display]`, `window/size/viewport_width=1280`, `window/size/viewport_height=800`.

## Size and screen order

- **First frame 1280 by 800.** The game reported "recording movie in 1280×800"; its window was 1280x800.
- Frame 640: the list of modes held still. Frame 705: the setup screen with the flashing warning, after "Against the computer". Then Up, Up, Enter ("I understand, start") and Escape on the How to Play card. The match from frame 947.
- No stretch over the line was counted before the match began (the first is at frame 2789). Nobody saw the frames, so "no fight before the warning" is not confirmed by eye.
- The first start (the G23 part) was closed by the script after 20 seconds with nobody to answer; it is no G23 record.

## The match

- Seed 16215799, 29,310 ticks (about 8 minutes), to a result; the end card saved by the keys; the saved match replays to the same state.
- Player one by recorded key presses: 121 attacks, 94 beams. Player two the computer.
- All five moments: beam, clash or struggle, signature, building down, knockout.
- Picture moving: 29,500 different frames of 29,770; the still end card (249 frames) left out of that check.

## The analyser's reading

30,718 frames at 60 a second, 1280x800, the whole recording (menus and warning included), read at full size.

| | worst second | limit (RL-318) |
|---|---|---|
| primary | **4** | 2.5 |
| area 15% lower | **5.5** | 3 |
| two-second memory | **4.5** | 3 |
| red | 0 | 0 |

Dips: 0. Changes within 15% above the area line in the worst second: 0 of 8. **Verdict: FAIL.** 510 general changes counted in all; ten stretches over 2.5 on the primary reading.

## Where (match ticks are about; they are the frame minus 947)

What the saved match shows happening in each stretch. It says what was on screen at the time, not what caused the count.

| ticks | worst in a second (primary) | also over | what was happening |
|---|---|---|---|
| 1842-1908 | 3.5 | area, two-second | rush attacks, a charge, people leaving; split screen closes |
| 3149-3188 | 3 | | a charge; split screen opens; a chase and a beam aim |
| 7673-7720 | 3.5 | area | a heavy hit and a slam into the ground |
| 8126-8178 | 3 | area (4) | a chain and a burst; split screen opens and closes at once |
| 8491-8579 | **4** | area (**5.5**), two-second (4.5) | tumbling landings after a slam; split screen closes |
| 10348-10407 | 3.5 | area | a signature beam with a cut-in panel; split screen opens |
| 11694-11746 | 3 | | a beam hit and launch; a hard cut to the other side |
| 12815-12837 | 3 | | a signature beam with a cut-in panel |
| 16673-16694 | 3 | | a rush and heavy hit; split screen closes |
| 19087-19131 | 3 | | rush exchanges |
| 14290-14365 | not over | area (4.5), two-second (3.5) | a beam clash resolving into a house, with a cut-in panel |

## What it means for G21

**It does not count, on five grounds:** a runner (RL-299); not the testers' package or its checksum; one match where at least three are wanted (RL-303); the picture check is not built (RL-298 condition 3); Linux only.

**What it does show:**

1. The method works end to end at 1280 by 800: the screens in order, a scripted player, all five moments, the end card saved and replayed.
2. **This build in its locked mode reads FAIL on its own match.** If the testers' package reads the same way, G21 fails. The over-line stretches are of the same kinds as in the browser readings: the view moving, split screen and cut-in panels, beams, slams.

## Not proven

- No person has seen any of these frames.
- Software drawing: a person's graphics card draws differently.
- Another seed gives another match.
