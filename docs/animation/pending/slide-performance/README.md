# The proud slide, off (Animation, 2026-12-22)

Design: `docs/animation/slide-performance.md`. Three patches, applied in this order on main. All off: nothing changes on screen without a flag. These replace the ones committed as f76b4cd9d; only the fall pose changed.

| Patch | Paths | What it is |
| :--- | :--- | :--- |
| `tumble-brace.patch` | render/anim | A skid that slows into a tumble braces too, read from `f.tumbleT`. Switch `--tumble-brace`. Stands alone. |
| `slide-proud.patch` | render/anim, data/anim | The proud fighter's slide in beats, and the short slide's one shape. Switch `--slide-proud`. Data `data/anim/slide.json`; poses `render/anim/tools/waves/slide1.mjs`. |
| `slide-schema.patch` | tools/schemas, tools/fixtures (Tools' grant) | The schema for `slide.json`, its map line and four fixture cases. Needed with `slide-proud.patch`. |

**Timing.** Flat, turn, the try and the fall move on by the share of the starting speed left, with a floor of a few ticks each. The try that works goes by speed: the brace under 900 units a second (`claw_below`), getting up under 400 (`rise_below`). A landing that arrives under 900 goes straight to the brace. Between the fall and the brace a fast body lies down on hip and elbow. A bounce of `hop_ticks` or fewer counts as ground. The failed try fires when the leading heel passes a real crest; `pitch_by` is the fallback. A start under `short_below` plays one shape and then the ride.

**Checked** (scratch copy, main at 2477e4bf0): `anim_check --set=sp`, 0 failed; `validate.js`, 0 errors; pose lint on the eight poses, 0 issues, and their joint limits, 0 breaches; the outlines at 45, 77 and 93 pixels; pictures of three staged throws beside today's (taken before the fall pose was widened).

**Not checked:** the widened fall in the game, and `--set=sp` since it (drawn as an outline only; the change is pose data); the hip-and-elbow pose at its real threshold (no staged throw reached it); the whole anim_check and the push set; Combat's own throw and the mended trench (the pictures are Animation's own staged launch); a look-gate side by side and the flash modes, due when the switch goes on; the crest beat on folded ground; a skid that becomes a tumble from a real launch (the test calls the read itself).

**Known.** In today's build some staged throws stop from well over 900, because the sim ends a roll on its own time limit (`sim/world/contact.gd`, the capped tail). On those the brace and the get-up play on a body that has stopped; nothing in the pose covers it, and World has the line. Feet are not placed while he rides out. The beaten and furious read is taken and held, and picks no pose yet; it is Animation's own copy until Simulation's shared read exists.
