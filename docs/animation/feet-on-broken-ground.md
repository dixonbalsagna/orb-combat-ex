# Bodies on broken ground

Animation, 2026-12-21. For the planet-and-ground task (`docs/ep/proposals/planet-and-ground.md`). This is how bodies meet ground that is no longer smooth: what we have, what is missing, and the order of work. Everything here reads the ground and writes nothing to it.

## The short version

- **Standing** already bends to a slope a little. **Lying, getting up and falling over do not**: on a crater wall the body is drawn flat, with one end in the air and the other in the dirt.
- Almost everything we need can be drawn from reads that exist. Two things need other people: the height the ground is **drawn** at (Rendering), and, only for mud outside the wetlands (which already read as mud), a **wetness** value (World's bones page).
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
| **Mud** | the look is known; a wetland already reads as mud | heavy, sticking feet; a pull before each step. Wet soil elsewhere needs a wetness value | mostly |
| **A landing that leaves a crater** | a crumple by impact speed; a bury that holds | the pose that belongs: on one knee and a fist at the middle of a bowl after a chosen landing; flattened and printed into it after a forced one; scaled by the crater's depth against the body | yes (`crater`, `embed`) |
| **Lying** | face-down and on-back poses | the body follows neither the slope nor the bowl: legs and head float or sink | yes |
| **Getting up** | push-ups chosen by wear | uphill: a hand planted above, climbing to the feet; downhill: rolls the legs under; in sand it slips once | yes |
| **Dragged** | nothing; no drag exists in the sim | a trailing body: hips and heels on the ground, arms behind, bumping over the columns. Comes with the spear tackle | yes for the pose; the drag itself is Simulation's |
| **Skid in sand** | skid poses by speed and facing; only the hips tilt to the slope | ploughing: heels buried, leaning back hard, a short stop | yes |
| **Skid on ice** | the same | gliding: spread, low, spinning a quarter turn, hands trailing | yes |
| **Skid in mud** | the same | grinding in deep, pitching forward as it ends, a hand and knee stuck (the slide is no shorter) | mostly |
| **Skid and tumble on rubble** | the same | jolts over the heaps | yes (`S.rubble`) |

## Ledges, ramps, edges and holes

Ledges are real steps of at most 0.8 of a body; steep soil edges reach 1.5 in two steps. Seen on Research's picture (`research/planet-ground/img/fight.png`): the broken ground is flights of blocks with square faces, and at the fight camera a body is small. **The leg and the line of the whole body read; hands do not.**

| Moment | What the body does | Poses that cover it | Missing |
| :--- | :--- | :--- | :--- |
| **Up a ledge at a run** | the lead knee drives high and the foot lands on top; the other leg trails long over the drop; a push off the lip carries into the next stride. A two-step soil edge is the same twice, second leg first | the step-up (`docs/animation/step-up.md`): a small dip of the hips, made for a rising bank | **2**: `step.stride` (knee up, trailing leg long), `step.push` |
| **Up a crater ramp on its back, off the lip** | lies to the slope as it climbs; at the lip the head and shoulders clear first while the legs still drag, then the whole body arches and flies | `skid.back`, `slide.brake` on the ramp; `gc.lip_launch` (kick, stream) and `gc.tech_flip` after | **1**: `skid.lip`, the half-off moment |
| **Standing on a block edge** | front foot on the lip, weight back over the rear leg. A foot with nothing under it is drawn back beside the other, never left hanging in the air. Pushed to the very edge: a wheel of the arms to stay on | the stance, with each foot placed on its own ground | **1**: `edge.balance`. The drawn-back foot is a rule, not a pose |
| **Out of a hole in one move** | a deep crouch, one hand to the lip, legs swung up and over sideways, and straight into the stance | the crouch of a landing; `lg.climb.stand` at the end | waits (EP, 12-21): these fighters fly, so a hop does; the vault would be 2 poses |

**Four new poses for now** (stride, push, lip, edge), shared by both fighters to begin with. Simulation will cap a step-up at 7.5 units a tick, so 0.8 of a body takes 8 ticks and the stride has something to follow.

**What the body cannot fix alone:**
- **A step taken in one tick pops.** If the sim lifts a running fighter 0.8 of a body at once, the body has to jump with it: it cannot be drawn lagging behind, because that is inside the block. The stride pose hides part of it. To look like a step it needs Simulation to take the lift over about 8 ticks (an eighth of a second), or to say "climbing".
- **The climb waits.** A hole is left by a hop or by flight.
- **Foot placing stops at 10 units either way** (an eighth of a body), so a ledge between the feet is not reached today. Park 2 raises it for steps.
- World holds ledges and steep edges back until a skid reads its slope over two body heights (`docs/world/planet-with-bones.md`). The ramp pose should read the same span, or body and skid will disagree at the lip.

Order: the edge rule and the stride go into park 2; the lip pose into park 4.

## What others would need to do

| Who | What | For |
| :--- | :--- | :--- |
| Rendering | a read of the drawn height at a point (what the shadow uses) | parks 1 and 2 on tile ground |
| World | wetness in the bones record | mud outside the wetlands |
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

Written, never run: `pending/lie-slope/` (a draft, off by default). It was built behind the wall-body checks for the next copy, which had the only test lane.

Skids by material are worked out in `skids-by-ground.md`.
