# Aura sentence check, main f3a551fb5 in Orb's state (QA, 2026-12-21)

Brief (EP, for Legal RL-431's condition): with `aura_pick` ON, is the aura card's line "In a fight your aura shows when you charge or attack." true in play?

**Verdict: PASS for the sentence as a local desktop match (one player against the computer). Not seen: the picture itself, and the LAN path.**

## How it was run
- A scratch copy of main at f3a551fb5 (`git archive`), put in Orb's state with `tools/orb-state.mjs` (57 keys, 0 wrong; `aura_pick`, `look_profiles` and `choice` on), imported and run headless through `tools/godot-run.sh` with its own data folder. One Godot lane, below-normal priority, 104 s, exit 0, 0 script errors.
- The probe saved a non-default aura (pattern black_plasma_waves, colour viridian) the way the card does, started Solo against the computer (Medium), and read every frame: the energy view's rectangle for each seat (visible and drawn), against the aura's own rule for charging or attacking (`VfxAura.is_active`). It writes nothing to the sim.
- The case is in `scripts/aura_case.gd.txt`; the log lines are in `aura1.log.txt`.

## What it showed (seat 0, the player; frames at about 60 a second)
| Phase | Frames | Drawn |
| :--- | :--- | :--- |
| Rest, nobody touches anything (6 s) | 360 | 0 |
| Rest again, 7 s after the last blow | 420 | 0 |
| Charging (right trigger held; 79 frames in the charging state) | 118 active | 118 of 118 |
| Attacking (the bot flies in and strikes for 25 s) | 539 active | 537 of 539 (the 2 are the ease-in, the first frames of a swing) |
| Not charging or attacking, in the charge and attack phases (1773 frames) | 955 drawn, 818 not | the drawn ones are the hold and ease-out after a charge or swing; none ran longer than 140 frames after the last one, 0 violations |

- The seat wears the **chosen** look, not the trial's: its packed look equals the card's choice and differs from the trial's (`chosen=true`, 3 layers).
- Seat 1 (the computer's fighter, no choice made, own glow) draws nothing from this view, as it should.
- So: nothing draws at rest or while only being struck, it comes up as a charge or a swing starts, and it fades away within the hold after the last one. That is what the sentence says. Docs/vfx/aura-choice.md says the same and also lists "in a struggle and through a transformation", which I did not play.

## Not covered
- **The picture.** Headless has no renderer, so I saw that the game draws the chosen look and when, not what it looks like. It needs one look at a real screen (or Tools' guarded off-screen capture) before the friend copy goes out, if Legal wants the colours seen.
- **B held and Y held do not charge** in this build (0 frames in the charging state); the right trigger does. Only the sentence's words are checked, not what a new player presses to charge.
- **The LAN path** (the friend's choice arriving in the hello and drawn on the other PC) needs two PCs and the network; not run (no ENet locally). The same `wear()` call draws it, and the host's own seat is what was read.
- Struggles, transformations, two players on one PC and both choosing the same look were not played.
