# A house falls into the hole under it (row `house_into_hole`)

Orb, 27 December, after a full beam into a village: the houses looked like tall buildings buried in the dirt. Orb wants to see the building destruction.

This is the effects' half: the pieces, the dust and the fall's plan. The house itself is drawn by Rendering's fall, and the floor height comes from World. Switch: `data/vfx/collapse.json` `into_hole.on`, off. Keep it off until Rendering's fall reads the same plan, or the pieces and the house will not keep time.

## What it does, on

| before | on |
|---|---|
| pieces start at the ground height on the fighters' line | from the house's own floor line |
| each piece's landing height is fixed when it breaks off | it lands on the ground under itself, as that ground is when it gets there; lying pieces go down if it is dug again |
| dust rises at the fighters' line's height | on the ground under each puff |
| the plan knows nothing of a hole | a drop of 75 units (one fighter) or more: no ripple wait, the walls break 0.15 s after the top, both fall to the bottom, leaning toward the deeper side |
| 8 buildings throw pieces; an older fall is removed before it has thrown any | 32 |
| buildings past the sim's 24 events a tick throw nothing from here | each is found and falls like the rest |

## Cost ceiling

Counted from the code, not measured. A piece or a puff is two quads.

| blast | pieces | puffs | quads at once |
|---|---|---|---|
| 8 houses today | 112 (7 a tier) | 150 (the cap) | 524 |
| 32 houses, no ceiling | 360 (the cap) | 150 | 1,020 |
| 32 houses, ceiling 540 | 192 (3 a tier) | 78 at most | 540 at most |

`into_hole.ceiling` sheds the dust first, down to `dust_min` (40 puffs), then each tier throws fewer pieces, keeping the largest. Nothing already in the air is removed to make room for a piece; the oldest puffs, which are shrinking, are. Eight houses stay under it, so they look as they would without it.

Other costs on: the ground is read once a tick under each piece and puff (at most 270 reads), and on the tick of a summary event every building is looked at once. Performance to time it.

## World: the floor height, `floorY`

- `floorY` on the `building_fall` event (`SimState.FxEvent`, default `NAN`): the height the building's floor stood at **before this blow dug anything**. On every event that names a building. Left out of `FX_FIELDS`, like `rubbleR`, so no reference match changes.
- Buildings past the 24th have no event of their own. The same name on the building record covers them; the effects read `floorY` from the event, then from the building.
- Without it, both halves use the floor line as it is now, which has already followed the dig. A house whose whole footprint is dug then starts down in the hole.

## Rendering: the same numbers

- `VfxCollapse.into_hole_on()`: the switch.
- `VfxCollapse.floor_of(S, event, building)`: the floor line.
- `VfxCollapse.hole_under(S, x, z, w, floor)`: `x` the drop under the building, `y` the side that is deeper.
- `VfxCollapse.wait_of(delay, drop)`: the ripple's delay, none over a hole.
- `VfxCollapse.plan(h, w, delay, away, drop, way)`: the tiers then break and land as the pieces do. `pose` scales the fall by `k`, so pass `drop / k` for a house drawn lower than its full height.
- Rendering's footing is the other half of what Orb saw: nothing drawn below the floor line but a short footing.
- The pool of 48 boxes (12 in front) holds 24 houses; past it a tier is not drawn.

## Checks

`render/vfx/tools/effects_check.gd` `_into_hole`: after a blast of 32 every house has thrown pieces; no piece starts below its floor line from before the dig; every lying piece is on the ground at its own spot; 32 houses stay under the ceiling; eight throw every piece; folded houses fall one by one; no hole, the plan is as it was. **Written, not run.**
