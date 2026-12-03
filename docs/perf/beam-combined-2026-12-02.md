# The wide beam, an aura and blasts in one picture

Performance and Platform, 2026-12-02, for the EP, in the quiet window. The first reading with a wide beam, an aura and blasts on screen together. Web builds of 7ac72811, built-in Radeon, 1280x720, High, Reduce flashing on.

- **main:** 7ac72811 as it stands (wide beams on).
- **parks:** main + VFX's `beam-width-cost`, then `carryon-look`, then `beam-width-cost2/apply-after-carryon.patch`.
- **base:** the old beam width and no aura (a scratch stand-in for the old look).

## Answer

**With the parks, the flight frame is over the budget as soon as one aura is up: +1.25 ms against 1.0.** Without the aura it is +0.62. The struggle frame is inside (+0.31).

ms added over **base**, mean of two rounds (medians in brackets):

| Arm | Flight | Struggle |
| :-- | --: | --: |
| main, with the aura | +4.29 (+4.25) | +0.81 (+0.85) |
| **parks, with the aura** | **+1.25 (+1.25)** | +0.31 (+0.35) |
| parks, no aura | +0.62 (+0.65) | +0.28 (+0.30) |
| base, the whole frame | 18.27 ms | 10.47 ms |

- **The budget** (Look Profile spec, section 6): at most 1.0 ms added at the middle and 1.5 at the slow end, "with both auras, two beams in a clash and four blasts on screen".
- **The aura is about 0.6 ms of the flight frame** (1.25 minus 0.62). The parks need about 0.25 ms more from somewhere.
- **The struggle frame does not price the aura.** The camera is pulled far out, the fighters are a few pixels tall, and the aura covers almost nothing there (+0.03). Read the flight frame for it.
- **The slow end:** struggle +0.30, inside 1.5. Flight not readable (the base arm's 95th is the sync-off pairing, 32 ms).
- **A pointer, not a reading:** VFX's `aura-medium` saved 0.24 ms on this look at Medium (`aura-medium-2026-12-02.md`), about the size needed. It does not apply at High, nothing like it has been timed there, and its look is VFX's and Orb's to judge.

## What is in the picture, and what is not

- **One aura, not two.** Only the Protagonist has an aura look in L3 (`blue_jump_sparks` here). A second would add more, untimed.
- **Blasts:** four in flight in the sim in every arm, drawn as they are drawn today. So they cost the same in every arm and are not part of the "added" figures. **Not all four are in view:** the saved flight frame shows one.
- The struggle frame is two beams in a clash; the flight frame is one beam.
- Not read: 1080p, Medium or Low, the other three looks, a second PC, the Windows program.

## How it was read

- A frozen frame drawn 360 times with sync off. The arms were checked headless to freeze the same sim state (same gameplay hash).
- **16 of 16 runs valid:** load 6% at most, no Godot process, no other capture browser. The two rounds agree to 0.02 ms.
- Records: `runs/7ac72811/beam-combined/`; table: `runs/7ac72811/beam-table.txt`. Saved frames show the fighters and stay in scratch.
- Tools: `tools/beam-width/` (`--shots 4 --look blue_jump_sparks`).
