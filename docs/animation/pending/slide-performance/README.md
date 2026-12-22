# The proud slide, off (Animation, 2026-12-22)

Design: `docs/animation/slide-performance.md`. Three patches, applied in this order on main. All off: nothing changes on screen without a flag.

| Patch | Paths | What it is |
| :--- | :--- | :--- |
| `tumble-brace.patch` | render/anim | A skid that slows into a tumble braces too, read from `f.tumbleT`. Switch `--tumble-brace`. Stands alone. |
| `slide-proud.patch` | render/anim, data/anim | The proud fighter's slide in beats, and the short slide's one shape. Switch `--slide-proud`. Data `data/anim/slide.json`; poses `render/anim/tools/waves/slide1.mjs`. |
| `slide-schema.patch` | tools/schemas, tools/fixtures (Tools' grant) | The schema for `slide.json`, its map line and four fixture cases. Needed with `slide-proud.patch`. |

**Timing.** Beats move on by the share of the starting speed left, with a floor of a few ticks each. The failed try fires when the leading heel passes a real crest of the ground (a column higher than both neighbours); `pitch_by` is the fallback where the ground has none. A start under `short_below` plays one shape and then the ride. A hop off a crest carries the beat on (`gap_ticks`).

**Checked** (scratch copy): `anim_check --set=sp`, 0 failed; `validate.js`, 0 errors; pose lint on the seven poses, 0 issues.

**Not checked:** the whole anim_check and the push set; how it looks (no picture or clip yet, so no look-gate side by side); whether the crest beat fires on the folded ground (the staged slide was not read for it); a skid that becomes a tumble from a real launch (the test calls the read itself, because the staged landings arrive at their tumble by a `land`).

**Known.** The staged slide lasted about half a second of sliding, shorter than the page's tier 3 reference, so the beats are timed tight (4 to 5 ticks each). Feet are not placed while he rides out. The beaten and furious read is taken and held, and picks no pose yet; it is Animation's own copy until Simulation's shared read exists.
