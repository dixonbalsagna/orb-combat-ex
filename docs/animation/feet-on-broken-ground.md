# Bodies on broken ground

Animation, 2026-12-21. For the planet-and-ground task (`docs/ep/proposals/planet-and-ground.md`). This is how bodies meet ground that is no longer smooth: what we have, what is missing, and the order of work. Everything here reads the ground and writes nothing to it.

## The short version

- **Standing** already bends to a slope a little. **Lying, getting up and falling over do not**: on a crater wall the body is drawn flat, with one end in the air and the other in the dirt.
- Almost everything we need can be drawn from reads that exist. Two things need other people: the height the ground is **drawn** at (Rendering), and a **wetness** value for mud (World's bones page).
- First park: **a lying body lies along its ground.** It is where a crater is seen most: the body at the bottom of one.

## What the body can read today

| Read | What it gives | Note |
| :--- | :--- | :--- |
| `WorldTerrain.groundY(S, x, z)` | height, with craters and trenches in it | columns 32 units apart, under half a body; the generated land under them is coarser (128) |
| `WorldWater.floorAt / depthAt` | where a body stands in water, and how deep | |
| `WorldContact.surfaceAt / lookAt` | soil, sand, rock, paving, rubble; finer: ice, snow, frost, mud, turf, ash, crust, shingle | |
| `S.rubble[column]`, `S.scorch`, `S.crack` | heaps, burns, cracks | `groundY` does not include the heaps |
| `crater` event | where, radius, depth, who made it | |
| `land`, `bounce` events | speed into the ground, slope, surface, how long | |
| `embed` event | depth and radius of the hole | the body uses only how long it is held |

Not there: a surface normal (two height reads give it), a cross slope (the fight is side-on, so one direction is enough), a wetness or snow-depth number.

**The drawn ground is not always `groundY`.** Near the camera the tiles draw a little above it, and the figure is lowered to match (`render/core/pane_world.gd`, the shadow already follows the drawn slope). A two-point read for tilting a body should use the same height the shadow uses. That read is Rendering's to give.

## Case by case

Rendering's slabs lie behind the fighters' band, so nobody stands on a slab in the first version. A slab is left to the second.

| Case | What exists | What is missing | From reads alone? |
| :--- | :--- | :--- | :--- |
| **Standing on a slope** | each foot is placed on its own ground, the hips follow the mean (within 10 units) | gentle slopes are ignored; the foot itself stays level; no weight shift to the downhill leg; no wide, braced stance on a steep wall | yes |
| **Crater wall** | the same foot placing | a stance for it: uphill knee bent, downhill leg long, a hand down on the steepest; the lip, where one foot has nothing under it | yes (slope, and `crater` for the lip) |
| **Loose sand, snow** | landings and runs are softer by surface | feet sink (ankles gone, knees higher to pull them out); no sink while standing | yes. The sink is drawn only: the ground is not pushed |
| **Ice** | the sim slides further | a wide, low, arms-out balance; small catches; no confident stride | yes |
| **Mud** | the look is known | heavy, sticking feet; a pull before each step. Needs wetness to tell wet from dry | partly |
| **A landing that leaves a crater** | a crumple by impact speed; a bury that holds | the pose that belongs: on one knee and a fist at the middle of a bowl after a chosen landing; flattened and printed into it after a forced one; scaled by the crater's depth against the body | yes (`crater`, `embed`) |
| **Lying** | face-down and on-back poses | the body follows neither the slope nor the bowl: legs and head float or sink | yes |
| **Getting up** | push-ups chosen by wear | uphill: a hand planted above, climbing to the feet; downhill: rolls the legs under; in sand it slips once | yes |
| **Dragged** | nothing; no drag exists in the sim | a trailing body: hips and heels on the ground, arms behind, bumping over the columns. Comes with the spear tackle | yes for the pose; the drag itself is Simulation's |
| **Skid in sand** | skid poses by speed and facing; only the hips tilt to the slope | ploughing: heels buried, leaning back hard, a short stop | yes |
| **Skid on ice** | the same | gliding: spread, low, spinning a quarter turn, hands trailing | yes |
| **Skid in mud** | the same | stopping dead and pitching forward, a hand and knee stuck | partly |
| **Skid and tumble on rubble** | the same | jolts over the heaps | yes (`S.rubble`) |

## What others would need to do

| Who | What | For |
| :--- | :--- | :--- |
| Rendering | a read of the drawn height at a point (what the shadow uses) | parks 1 and 2 on tile ground |
| World | wetness in the bones record | mud |
| Simulation | a dragged state | with the spear tackle only |
| VFX | sand thrown from the heels, mud from a pulled foot | the material reads to the eye mostly through what flies |

Nothing above asks the ground to change. Where a foot sinks or a body is printed into a bowl, only the body moves.

## The parks, in order

Each has its own switch, lands alone, and ships with stills before and after.

1. **Lying along the ground.** A body that is down, knocked flat or getting up turns to the line between the ground under its head and under its hips, about the point that touches. Steep limit, eased in and out, level ground unchanged to the bit.
2. **Feet that take the slope.** The sole turns to the ground, gentle slopes count, weight goes to the downhill leg, and a braced crater-wall stance past a steepness.
3. **The crater pose.** Kneeling fist for a chosen landing, printed flat for a forced one, sized by the crater.
4. **Skids by material.** Sand ploughs, ice glides, mud sticks, rubble jolts.
5. **Sinking feet** in sand, snow and mud, standing and walking.
6. **Getting up on a slope.** Uphill and downhill.
7. **Dragged**, with the spear tackle.

## First park, state

Being written in scratch; not run yet. It waits its turn behind the wall-body checks for the next copy.
