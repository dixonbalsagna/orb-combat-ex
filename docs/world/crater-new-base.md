# A crater inside a crater: the game against Orb's rule (World, 2026-12-18)

The EP's brief, from Orb in the ground toy: old craters are the new base level, a new blow digs down from there, and ground is never lifted. Proposal only; nothing in the game has changed.

## What the game does

Craters are records in the planet store; the height is the field's ground plus every record (`sim/world/store.gd`, `_scan`). With `craters.json` `globe.flatten` on, which it is, a crater is cut on a level floor. It differs from Orb's rule in three ways:

1. **It lifts the downhill side.** Inside the lip the ground is brought to the height of the untouched ground under the crater's centre, up or down. On a slope the low side is filled: **the raised drum Orb saw in the toy**.
2. **A second blow can lift ground already dug.** Where craters overlap, the level is the mean of their centres' untouched heights, so a new blow uphill of an old one raises the floor.
3. **A new rim rises inside an old bowl.** Every crater adds its whole profile, rim included.

The depths do add, as Orb wants.

## Measured

[runs/crater-new-base/probe.gd](runs/crater-new-base/probe.gd): a small planet, a slope of 698 units in 1,200. A crater of radius 600 and depth 150, then one of radius 200 and depth 60 inside it.

| Small blow placed | Now: first blow lifts | Now: second blow lifts | Now: its middle drops | Proposed: lifts | Proposed: middle drops |
| :--- | :--- | :--- | :--- | :--- | :--- |
| uphill | 128 of 421 points, up to 254 | the whole footprint, up to 92 | -16 (it **rose**) | none | 60 |
| downhill | the same | 144 of 1,793 points, up to 9 | 150 (more than its depth) | none | 60 |
| middle | the same | 1,264 points, up to 16 (the rim) | 60 | none | 60 |

With flatten off, only the third fault remains (rims, up to 16).

## Proposal

Two changes in `_scan`, about ten lines ([runs/crater-new-base/prototype.diff](runs/crater-new-base/prototype.diff), tried in a scratch tree, not a park):

1. **The level floor only cuts.** `lift = min over the craters holding the point of w x min(0, height at the centre - height here)`. Ground above the centre's height is cut down to it; ground below stays. A further crater can only lower the ground.
2. **A newer crater's rim is not laid inside an older bowl.** Outside older bowls rims are as now.

**Where it still differs from the toy:** the toy cuts everything standing higher than the ground at the blow, older crater walls included. This cuts only the hill, down to the centre's untouched height; older bowls keep their shape and the new depth adds to it. To cut old walls too, each record would need the surface height at its blow, a larger change I don't recommend.

## What it would move

- **Golden, 6 of 90 rows:** tick-0 state, crippling (forced), the intro phase, composed intros, the swap match and the planet world (whose recipe crater moves from tick 1485 to 948). The other 84 pass.
- **Replays:** this is a code change that the replay's data hash does not see, so a saved replay with a crater would drift. Whether to guard that is Simulation's call.
- **`crater_flatten_check`: 8 rows fail.** They were written for a level floor ("no hump inside 0.9 of the radius", the floor past the ceiling). They would be rewritten as "nothing is lifted, and nothing above the centre's height is left".
- **The look:** on a slope the floor is no longer level; the downhill side follows the hill, a tilted bowl. It needs the look gate, at Orb's kind of place.
- **Rendering:** by my reading no shader change (the vertex bowls draw each crater's own profile and the ground tiles carry the difference). Not checked in the picture.

## Needs

Orb's or Game Design's yes on the tilted floor on slopes. Then I park it with the check rewritten and the goldens listed.

## The level floor on a hillside (globe.flattenHeld, off)

A level floor cut into a slope has to let go between the bowl's radius and 1.45 radii. On a mountainside that leaves a wall of about 80 degrees. Held, the floor cuts no deeper than lets go at the repose slope (51 degrees), or at `flattenSpare` (0.35) more than the hill where the hill is already steeper: about 70 degrees on a 66 degree mountain. A hole is never gentler than its hill.

What it costs: the floor is level to 0.9 of the radius only on hills up to about 25 degrees. On a 39 degree hill it is level to about half the radius, and the hill shows in the rest. Keeping floors level on steeper hills means letting the wall be steeper than the repose slope.
