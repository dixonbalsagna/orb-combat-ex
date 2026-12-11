# Park: a body that goes through a roof keeps the house's depth to the street (World, 2026-12-11)

**The fault** (Rendering's roof-break look): the roof hit ended the aim, so the body's depth eased back toward the fight's line while he was still falling. He left the standing house through a wall he never broke. The new check row reproduces it on the landed code: **47 of 47** sends leave the house's depth on the way down, by up to 186 units, and none is inside it at the street.

**The fix** (`sim/world/brunt.gd`, two places):
- `roofHit` sets the body to the house's own depth (its centre), whichever side of the line the house stands.
- `stepZ` holds that depth from the roof until his **first ground contact**. After that it eases back as today.

`roof-depth-hold.patch`: `sim/world/brunt.gd` and `sim/world/tools/roof_send_check.gd`. Applies on `c7d8ecec6`.

**Whose lines:** all World's. `sim/core/fighter.gd` calls `stepZ` but is not changed, and the director's ease-back (`DirPlane`) already waits while he is launched. **No grant needed.** No data or schema change: it is part of the roof send, so it is off with `data/biomes/roof.json`.

## Check rows (new, in `roof_send_check`)

| Row | Result |
| :--- | :--- |
| From the roof to the street, the body stays inside the house's depth | 0 of 47 leave it; 47 of 47 inside at the first contact |
| The same into houses in front of the line (section 6's allowance: within 600 units, bent up to 45 degrees) | 8 flown, 0 leave it |

The front-side row flies on planet 3: houses in front of the line within 600 units are rare on planet 7 (4) and common on planet 3.

## Section 6 (nearest row, in front or behind)

The depth held is the house's own centre, so it works the same on both sides. The cone allowance itself is the planner's (Encounter's), not in this park.

## What is left as ruled

After he meets the street his depth eases back to the line, as for any body. In Pile-On a felled body goes away when it lands, so this is not seen. A body that skids on a slope (about 1 send in 47) eases back during the skid, and could pass through the foot of the front wall then.

## Checks

`roof_send_check`, `pack_land_check` and `brunt_check` 0 failed; the negative control fails both depth rows; GDScript parity with the switch off: golden check passed (on `c7d8ecec6` plus the patch); Simulation's `fall_flight_check` 0 failed (on `56cf49b98` plus the patch). Records in `docs/world/runs/roof-depth-hold/`.
