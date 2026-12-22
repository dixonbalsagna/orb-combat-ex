# A sent body meets a building: the body's side

Animation, 2026-12-21. Orb: "I want fighters treated as ballistic projectiles when hit hard enough." The physics is the sim's (`sim/core/meet.gd`, `docs/architecture/projectile-meet.md`); this is what the body does with it. It draws only when the meeting is on (`S.meetOn`, off in every build today), so landing it changes nothing anyone sees. `--no-wall-body` is the before.

## Which bodies

The next copy has the meeting on and solid walls off. The layer reads the meeting's `building_hit` event and its hold, and `S.meetOn`; it never reads `wallsOn`. So it draws for whatever the sim says met a building:

- a launched fighter,
- a juggled body in a Pile-On,
- a fighter or pack body knocked there by a send (Simulation's marked rushes), which is not "launched" and is held all the same.

A fighter's own dash, dodge or approach meets nothing, so nothing is drawn for it.

## What a body did before

Measured on the sim with the meeting on, drawn by the game's own animation:

| Outcome | The sim | The body, before |
| :--- | :--- | :--- |
| Through | loses a little speed, the building breaks | nothing: it keeps tumbling |
| Embed | holds still for half a second | **spins on the spot against the wall**, then falls head first |
| Bounce | comes back off the face | the same tumble, reversed |
| Stop | stops dead, slides down | spins while sliding |
| Glance | loses speed along the face | spins along it |
| Down onto a roof | **passes through the building to the ground** | there is no roof landing to draw |

## What it does now

| Moment | The body |
| :--- | :--- |
| The last ticks before a face (launched or juggled) | curls: forearms up beside the head, knees in, a shoulder turned to take it |
| Contact | snaps flat: thrown back into the wall (one arm flung up, the legs still going, the head snapped back), or chest first (cheek turned, a knee driven in) |
| Embed | hangs in the hole, flat on the wall, one arm up and one low, the head fallen to one side, sagging; then strains, plants a sole and a palm, and prises loose |
| Stop | the same hang, sliding down, then tipping off |
| Bounce | the slap, then the chest thrown out with the head and limbs a beat behind |
| Glance | the slap at 60%, gone quickly |
| Through | folded round the broken edge, then back to the tumble |
| Off a roof's edge out of a skid | the hips drop past it, the hands catch at nothing, the legs kick over |

The body's own give (the middle crumples, the limbs carry on) comes from the ragdoll that was already there. The spin the sim keeps turning is taken back out while he is against the wall, and handed back as he comes off, so nothing jumps.

Which side the wall is on comes from the event: thrown in backwards (the usual case) or chest first. A face met in depth turns his back to it.

## Parts

- Poses: wave `wall1` (`render/anim/tools/waves/wall1.mjs`, prefix `wh.`), 14 one-pose sequences on the one skeleton. Both fighters and the pack share them.
- Numbers: `data/anim/wall_body.json` (schema grant: Tools).
- Code: `AnimFighter.on_wall_hit`, `_wall_layer`, `_wb_brace_layer`, `_wb_roof_layer`; `RenderAnim` passes it the `building_hit` events that carry a side. The older events of that name carry none and are ignored.
- Reads the sim and writes nothing to it. The curl uses the sim's own sweep (`WorldStructures.sweep`) along this tick's speed.

## Checked

`_test_wall_body` (in the push set): one body sent at a building for each outcome, with the layer and without, on the real sim. Held, the torso stays within 20 degrees of upright (93 without); nothing turns the torso more than 45 degrees in a tick coming off; no new joint violation; the curl shows only in the last ticks; with the meeting off, or with the older event, nothing runs.

## Not done

- **No curl before a knock.** The curl reads a flight's speed; a body knocked in by a send takes the contact poses without it.
- **The skid off a roof never happens yet.** A launched body falls through a roof to the ground, so `roof_off` only plays if a skid on a roof ends at its edge, which is checked by hand-setting that state. A roof landing needs World and Simulation first.
- Stills were taken of the embed only. The bounce, the fold going through and the curl are checked by numbers, not by eye.
- No per-fighter difference: both take a wall the same way. Easy to add as a second wave if Orb wants it.
- The pair carried into a wall (the spear tackle) is on paper: `spear-tackle.md`.
