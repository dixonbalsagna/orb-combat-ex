# The place mask on two axes: a town's ground stays round its town

Rendering, 18 December 2026, on the EP's go. It was found while taking G2b's strata stills.

## The fault

Near the line, the tile ground draws a place's ground (`render/core/tile_field.gd`): a town's city or village palette, and, where World's lots aren't there, the strip's heights.
- **The old mask:** it marked a column whenever any building stood within `TILE_PLACE_MARGIN` plus `TILE_PLACE_EASE` of it along the line. It read the building's x only, never its depth. The mark then held for the whole band, 3,400 units either side of the line, easing out over 1,500.
- **World's places everywhere:** the default planet has 3,372 buildings, and 2,215 of them stand 6,000 units or more off the line. Only 739 are within 3,400.
- **The result:** the mask marked all 4,800 columns, on main's data and in Orb's state alike. The whole near band along the line drew in city greys, over mountains, plains and forest. G2a's biome patterns and G2b's strata could hardly show near a fight, and it may be part of Orb's "flat, grey ground".

## The change (switch `data/render/places.json` `mask2d`, page words `placemask` and `noplacemask`; the `place_mask` trial row turns it on in Orb's copy)

**The two-axis mask:** a grid of 128-unit cells along the laid line (wrapping round the planet) and across it, for 4,900 units either side.
- **Marking:** every building whose footprint reaches the band marks its own footprint, plus `TILE_PLACE_MARGIN` round it, by its x and its depth.
- **Distance:** a chamfer pass both ways gives each cell its distance from the nearest marked cell. The weight eases out over `TILE_PLACE_EASE`, as before.
- **Reading:** `place_at(x, z)` reads it bilinearly at a point's place along and across the laid line. A building's depth uses the same side as the laid frame's (`t × p`).
- **Its three readers:** the field world's node build, `palette_at`, and the gen-2 node path.
- **The depth taper:** the band's taper with depth is kept.
- **Cost:** 75 ms at the match's start, once.
- **Switch off:** the column mask, exactly as before.

**Measured on the default planet:**
- **The near band:** the share of points within 3,000 units of the line that take a town's ground drops from 100% to 57%. The towns are dense along the line.
- **Heights:** World's lots are present (`_has_pads`), so a town's heights come from the records either way. Only the palette changes; the drawn heights don't.

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `place-mask.patch` | Rendering | `render/core/tile_field.gd`, `render/core/main.gd` (the switch), `data/render/places.json` |
| `grant-tools.patch` | Tools | `tools/schemas/render-places.schema.json`, its `map.json` entry, three cases, the `place_mask` row in `tools/trial-switches.json` |
| `grant-netcode.patch` | Netcode | `net/tools/trial.gd`: `place_mask` in NOT_SIM (only the render reads it) |

All three apply on 1c47d6a07, checked on a clean copy of HEAD's files. `main.gd` was cut again on HEAD's copy, which now has G2b's lines.

## Checks

These ran on scratch copies of 8c12fde3a, with the mask on (`--placemask` on main's data, and the trial row in Orb's state). One Godot job at a time, below normal priority.

- **On main's data:** tile, crater_still, fore_line, ground, ground_link, ground_marks, drawn_place, shadow_share and drawn `--tiles` (the feet meeting the drawn ground) all pass, with 0 SCRIPT ERROR.
- **In Orb's state** (45 keys of 42 rows, 0 wrong): the same set passes, except crater_still's swing-edges row (14.44 px against 12).
  - It fails identically with the mask off on today's Orb state, where World's crater cut is on. It's the swing-edge glitch the EP has given me next (seeds 6, 7 and 9), not this change.
- **CI's data job:** passes, 41 of 41. The git-listing steps ran with a throwaway scratch repo.
- **Flash** (Orb's state with the mask on, posed on the mountain at x 73,200, ticks 1 to 400, 1,024x768): both modes PASS.
  - Reduced: 1/1.5/1 at scale 1 and at scale 2.
  - Normal: 1/1.5/1 at scale 1 and at scale 2.
  - Each read is general / area / 2 s memory. The captures ran at 5.5 and 5.4 frames a second, both valid.

**Look stills** (Orb's state, web build, 1280x720, reduced flashing). A scratch fixture keeps the pair at a strip x; each pair is mask off on the left and on on the right. They show fighters, so they stay in scratch.
- **Mountain** (x 73,200, no building within 1,500 along or 3,000 across): the slopes drew as grey city ground. Now they're the mountain's own rock and grass tones, with G2a's pattern. About 480,000 px change a frame.
- **Plains** (x 83,250, likewise clear): the hill drew grey. Now it's green plains with G2a's pattern. The towers far behind stay. About 110,000 px a frame.
- **Forest** (x 92,250, the forest spot farthest from a building, 1,544 units): no change. The trees and the water fill the frame and no ground near the fight is visible. Every forest spot on this planet has a town within 1,500 units along the line.
