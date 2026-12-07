# Contact make-up: a blow in reach that a joint limit leaves short (Animation, 2026-12-05)

Render only. It came from window 6's gate: `anim_check`'s live reach row (3 units allowed) failed at seed 12345.

## Two faults, not one

| | The knee (mix, snappy, fluid) | The jab (fluid) |
| :--- | :--- | :--- |
| Short by | 3.29 units | 4.20 units |
| Cause | **It was out of reach and filed as in reach.** When the target was further off the limb's line than the limb is long, `excess` dropped the forward distance the lunge and the step could not cover | **In reach, and the shoulder cannot turn there.** A jab steeply up at a head: 29.6 units from the shoulder on a 30.5 arm, and the joint limit stops the hand 4.9 short in three dimensions |
| Fix | `excess` counts the forward shortfall. Bookkeeping only: no pose changes | The body makes up what is left over 2.5 units, while the contact is held |

Neither is new. A fighter is about 75 units tall, so 4 units is a few pixels at fight zoom: not a visible whiff. The tolerance stays at 3.

## How often: main fails this row too

The live row reads one seed. Over 30 seeds, mix and fluid (60 match runs of 4,200 ticks), with the same probe:

| Tree | Runs with an in-reach blow 3 or more short | Worst |
| :--- | :--- | :--- |
| main 59ddae54 | **2 of 60** | 14.5 (a close jab at a head, seed 25) |
| window 6 | **2 of 60** | 7.7 (a knee of the first kind, seed 19) |
| main, with the fix | 0 | 2.5 |
| window 6, with the fix | 0 | 2.6 |

These are the check's own figures, taken at the contact solve, not from the finished pose. On the seed-12345 jab the finished pose is 2.87 short.

So the tuning did not create the fault: `medium-perfect-035` alone changes which blows seed 12345 throws, and gives both of the gate's two on the same ticks.

The 14.5 on main **would** show as a gap (a fifth of a body height). The body is set back 20 for a rival that close, and the arm then cannot turn up to the head. The make-up gives 12 of it back in the solve; what is drawn of it was not measured.

## The make-up

For a hand or foot solved by IK, on a blow counted in reach (`excess` at or below 0) that still ends more than `MAKEUP_ALLOW` (2.5) short on the plane, the hips move by the rest, at most `MAKEUP_MAX` (12), **whichever way brings the hand or foot to the target**. That is not always toward the rival: the seed-12345 jab moves back and up.

It comes in over the last quarter of the contact blend (`MAKEUP_FROM` 0.75) and **lasts as long as the contact is held**, not only on the contact tick. The wind-up keeps its pose, and so does the follow-through once the blend falls below that. A held contact that follows a recoiling defender keeps being made up: the seed-16 kick grows from 1.1 to 3.75 units over six ticks, then eases out.

`RenderAnim.contact_makeup`; `--no-contact-makeup` is the before.

## What is drawn

Window 6, the finished pose with the switch off and on, tick by tick (a fighter is 75 units tall). The make-up ran in 11 of 61 match runs (30 seeds mix and fluid, and seed 12345 fluid). **5 of those 11 show a difference over 0.3 units**, on 4 seeds.

| Case | Drawn |
| :--- | :--- |
| Largest: seed 16, the Protagonist's kick, ticks 3478 to 3488 (mix and fluid) | 3.75 |
| Seed 20, fluid, tick 1405 | 1.9 |
| Seed 12345, fluid, the Anti-hero's jab, tick 1706 | 1.7 |
| Seed 30, mix, tick 3441 | 0.55 |

The largest change in one tick is 1.9 units. In the web build all of these read as natural, with no lurch.

- The solve asks for more than is drawn: up to 7.45 (seed 30), of which the finished pose keeps 0.55.
- **With reduced motion on** the seed-16 case still differs; the seed-12345 jab and seed 30 do not (the jab does not come up short there; reduced motion calms several layers, so the target stands differently: not traced further). The capture tool's reduced mode forces reduced motion as well as Reduce flashing, so a still taken in it shows this. `anim_check` runs the look with motion at full.

The first cut applied the make-up at every blend weight, which moved the body on follow-through frames too, so it was narrowed.

## The check

`_test_contact_makeup` in `anim_check`: the Anti-hero's cross at 30 units with the rival 12 higher ends 6.00 short without the make-up and 2.50 with it. It does not depend on which blows a seed's match throws.
