# The air arrival (window 10)

World's hovering start puts the lower fighter in the air, level with the other. Until now that fighter played the ground landing in mid-air. This is the arrival for it.

## What it looks like

1. **Falls head first,** as the other one does.
2. **Turns over:** the knees come in under the body and the arms come wide.
3. **Brakes:** chest back, legs driven down and ahead, open hands out, eyes on the rival. The sim is slowing the body through this.
4. **Stops** on `entrance_land` (mode `air`), gives once at the knees, and settles into the air idle.
5. **Waits** in the air idle if it arrived first. In the staring pause its legs stay as they hover; the tension and the small beat of character play on the upper body.

With reduced motion there is no turn or brake: the air idle from the start.

## How it works

- Poses: `in.hold.air_turn`, `in.hold.air_brake`, `in.hold.air_give` (`render/anim/tools/waves/intro1.mjs`). Timings: `data/anim/intro.json` `air`.
- Code: `AnimFighter._intro_air`. It reads only the entrance events and the ground height: a fall that ends more than `min_lift` over the ground, and then the landing's `mode`. It calls nothing of World's, and writes nothing to the sim.
- Everything is keyed on the sim's tick, because the match clock is frozen.
- The pose underneath is held at the air idle, so the clock hands over to the fight with no step.
- Join smoothing is off for the fall and the stop (its own curves ease them) and back on for the wait.
- Switch: `--no-air-arrival` draws the old ground landing.

## Checks

`_test_air_arrival` in `anim_check`: the default match and the highest hover (1,289 units), and a composed opening where the hovering fighter waits. It reads the brake at the stop, no ground crouch in mid-air, the settle into the idle, no bone turning more than 45 degrees in a tick from the turn-over on, facing, joint limits, that the other fighter still lands, and that with the switch off the old crouch plays (so the row can fail).

`_test_intro_real` now holds the hover off while it runs: it is the ground opening's test, and on the default match its first fighter now hovers.

## Not covered

- **Skipped entrance:** a skip during the fall cuts straight to the fight, eased by the ordinary join smoothing, as a ground fighter is.
- **Dust:** the landing effects in mid-air are VFX's (World's note in `HOVER.md`).
