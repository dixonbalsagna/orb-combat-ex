# The proud slide, off (Animation, 2026-12-22)

Design: `docs/animation/slide-performance.md`. Three patches, applied in this order on **proof/throw** (they apply at 8ca7b932d; `slide-proud.patch` does not apply to main, where `render/anim/render_anim.gd` differs). All off: nothing changes on screen without a flag. These are the redraw the EP passed: low and on both feet from the brace to the stop.

| Patch | Paths | What it is |
| :--- | :--- | :--- |
| `tumble-brace.patch` | render/anim | A skid that slows into a tumble braces too, read from `f.tumbleT`. Switch `--tumble-brace`. Stands alone. |
| `slide-proud.patch` | render/anim, data/anim | The proud fighter's slide in beats, and the short slide's one shape. Switch `--slide-proud`. Data `data/anim/slide.json`; poses `render/anim/tools/waves/slide1.mjs`. |
| `slide-schema.patch` | tools/schemas, tools/fixtures (Tools' grant) | The schema for `slide.json`, its map line and four fixture cases. Needed with `slide-proud.patch`. |

**Beats.** Flat, turn, the try and the fall move on by the share of the starting speed left, with a floor of a few ticks each. The try that works goes by speed: the brace under 900 units a second (`claw_below`), the ride under 400 (`rise_below`). The brace and the ride are one stance: low, one leg dug out toward the travel, a hand down, the head up to the thrower; the ride sinks as the speed goes (three poses, blended by speed, eased by `ride_ease`). The stop is a knee and a hand for as long as the sim holds him, then up. A start under `short_below` plays one shape and then the stop. The brace from the hip or the fall comes over `swing_ticks` (10) with the hips lifted `swing_lift` (20) as the legs come through. A low body leans with the ground, the lean eased by `tilt_ease` degrees a tick. `ride_at` is gone.

**On the real throw** (groundThrow on, `tumble.endBelow` 900). Faults found there and fixed, each with a case in `_test_slide_proud`:
1. A body that rolls while it still slides hung in the air, up to 39 units (the flight's lean stayed in the root's shift).
2. Hip to brace was 71 units in one tick, and the leading foot passed under the ground.
3. After a full roll the body tipped 29 degrees (the winding lean's tracked angle turned a whole circle).
4. Under a roll the figure sank 12 to 19 units into the ground (the slope lean was applied after the roll was taken out).

**Checked.**

| Run, from these patches in a clean clone | Last line |
| :--- | :--- |
| Whole anim_check, proof/throw's own data (b632877c3) | `ANIM CHECK: 0 failed` |
| Whole anim_check, Orb's state (4dc9b9659) | `ANIM CHECK: 0 failed` |

- `tools/validate.js` at 8ca7b932d: 0 errors.
- The real throw with the entrance played, as a match starts (planet 7, Orb's state, out of the entrance's hole), one throw each way at tiers 2 to 4. Slides of 19.5, 32.4 and 54.5 body heights one way, 17.5, 26.3 and 42.4 the other; the same beats both ways; the first touch is the only big jump; the feet stay within 8 units of the ground through the ride and the stop.
- Pose lint on the eleven slide poses: 7 notes, all a hand target a few units past the arm's reach (5.8 at most), so the hand is drawn where the arm ends. That is how the passed pictures were drawn. Joint limits are gated by the whole anim_check.

**Not checked:** the flash modes, due when the switch goes on; a look-gate side by side of the flagged build in a real match (the pictures made are Animation's staged throws beside today's); the crest beat on folded ground; the hops between touches on rough ground; a person making the throw. The wall-meeting layer lays poses over the flight's lean the same way and has not been checked for the same fault.

**Waits on others.** Flat, turn and the try get another look once Rendering's never-below-the-ground park is in (the thrown body is hidden in the crater's bank there today). Tier 2 pictures wait for Camera's throw framing; my staging must leave 1.5 s between placing the fighters and the charge.

**Known.** The hip-and-elbow pose does not appear at tier 2: the brace speed comes first. Feet are not placed while he rides. At tier 4 the stop sits behind the heap's dust. The beaten and furious read is taken and held, and picks no pose yet; it is Animation's own copy until Simulation's shared read exists.
