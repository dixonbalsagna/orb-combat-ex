# ridges: a rubble heap drawn as mounds, not a strip running back (Rendering, 2026-12-14)

Item 1 of [Orb's playtest of 14 December](../../../ep/reviews/orb-playtest-2026-12-14.md): "light brown ridges extending vertically out of the crater towards the buildings in the background". World found the cause ([docs/world/ridges.md](../../../world/ridges.md)); this park confirms it through the game's own renderer on Orb's seed and fixes it. Every line is Rendering's. **Nothing changes in the sim**, so no golden moves.

One patch, `ridges.patch` (sha1 `a8225d8c6e12`), against main at `44ad2ed10`. It applies before or after `calm-split` (both orders checked). The five files it touches are the same on Orb's build (f53caca6) and on `44ad2ed10`, so the pictures, taken on Orb's build with and without it, are main's too.

## The cause, in the game's picture

When a house in row 0 or 1 falls, the sim adds its rubble to the one line it has, the fighters' plane. The ground band then carried each column's heap **at full height, unchanged, from the plane back to the far face of every fallen house over that column**, a deeper row's too, though a deeper row adds no rubble. Rubble only lands where no standing house of any row covers the column (`WorldStructures.pinned`), so in a city it fills the narrow gaps. A narrow heap kept at full height through depth is a ridge running away from the camera, tinted rubble brown in hard steps. That is Orb's picture.

Shown on Orb's build (f53caca6, Orb's full state, seed 11762653, Planet 7, the small planet, 2,560 columns), through the web build, in a staged scene: World's street, a crater, and the houses within 800 units knocked down; then both players held in the air beside it, so the camera looks down the street. The scene's code is `ridges-scene.patch.txt` (scratch, not for landing). Headless, the same scene leaves **one heap 6 columns (192 units) wide, carried from the plane 1,603 units back by a row-2 house that adds no rubble; 300 units behind the plane it stands 48 units over the ground either side.**

Pictures (git-ignored, they show fighters), main on the left, the patch on the right, the yellow box enlarged below:
- `docs/rendering/img/ridges/ridge-main-and-fix.png`: from above. **On main the brown ridge runs from the plane to the shore; with the patch only a low mound is left where the house stood.**
- `docs/rendering/img/ridges/ground-level-main-and-fix.png`: the camera at the fighters' height, where a fight usually is. The mound beside the red fighter stays; its crest is lower behind him, and nothing runs back.

## What changes

- **On the fighters' plane, nothing.** The heap the fighters stand on is the sim's, bit for bit (ground_check's slice row).
- **Behind and in front of the plane** the heap falls away as a mound of the sim's own heap profile, `(1 - u^2)^2`, no steeper than the sim lets a heap be (`RUBBLE_SLOPE`, 0.6): over 2.57 times its height, and at least 120 units.
- **Over a fallen house's footprint** a second mound of the same profile, so a levelled house still leaves rubble where it stood. It reaches as far either side of the footprint's middle as the footprint is deep, and never less far than the first mound.
- **A house too deep to add rubble** (rows past `RUBBLE_ROW_MAX`) no longer gives any heap a depth range.
- The street between a fallen row-1 house and the plane gets much less rubble than before (World's note). If Orb wants it filled, that is a third mound, not a strip.

## The lines

| File | Change |
| :--- | :--- |
| `render/core/ground_field.gd` | `heap(z, r, lo, hi)`: the two mounds (was the plateau); `_rubble_depths`: footprints of heap-leaving rows only, not stretched to the plane; comments |
| `render/shaders/ground.gdshaderinc` | `heap_at()` the same, with its slope in depth for the normals; `rubble_fall` in place of `rubble_edge` |
| `render/core/look.gd` | `RUBBLE_FALL` (from World's `RUBBLE_CREST_K / RUBBLE_SLOPE`, and 15 WS) in place of `RUBBLE_EDGE` |
| `render/core/planet_view.gd` | sets `rubble_fall` |
| `render/tools/ground_check.gd` | new rows: heaps in depth |

## Checks

- **ground_check's new rows** (a fallen row-1 house with a deeper one over the same columns, on a staged state): each heap column's range is the house's own footprint; the deeper house stretches nothing; the share on the plane is exactly 1; at every depth no taller than on the plane, no steeper than 0.6 (0.481 at most), nothing past the mounds; full height kept over 0.95 of what two mounds allow (a strip fails). Both materials hold `RUBBLE_FALL`.
- **The rows catch the fault:** run on the old drawing (`heap_control.gd.txt`, scratch), 2 rows fail: 19 ranges stretched to the plane, and full height kept 1.85 times as deep as two mounds would.
- **The 15 render gates plus feet_check, on main's data with the patch: all exit 0** (flash_reg, pane, tile, drawn --tiles, ground, ground_link, horde_draw, fore_line, dev_keys, drawn_place, outline, determinism, flash, shadow_share, hud_words, feet). feet_check matters here: feet and props read the heap off the plane through the same CPU twin, so they follow the drawn ground.
- **Flash, both modes, on the patch** (Orb's state, web build, at 960x540 and 1024x768, full and half scale): **all pass.** `collapse` (seed 12345, 1,500 ticks, front-row houses felled in view): Reduce flashing on 0.5 to 1.5 primary, 0.5 to 1 stricter; off 1.5, 0.5 to 1. The staged scene from its first tick (the blasts and the heaps rising, 700 ticks): on 0.5 to 1, stricter 0; off 0.5 to 1, stricter 0 to 0.5. No red flash in any. (Limits 2.5 and 3.)

## Risks

- Props, trees and feet that stood on a ridge now stand lower, with the ground (feet_check passes).
- The tint is unchanged: where the mound is 20 units or more, it is full rubble colour.
