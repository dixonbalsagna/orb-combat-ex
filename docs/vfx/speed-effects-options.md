# Selling speed: options for zips and other fast moves

VFX, 15 December 2026, for Orb's playtest item 1 (`docs/ep/reviews/orb-playtest-2026-12-15.md`). Read from the code on 48d2b5f6b. Nothing was run and no build was opened, so how faint things look on screen is my inference.

## Why Orb sees no afterimages

| Where | What moves | What is drawn today |
| :--- | :--- | :--- |
| Pile-On | Your lunge at a body | A thin, generic head-and-body outline, not your pose. Each lasts 5 ticks (0.08 s) and fades. Off altogether if the picture drops to its lowest quality |
| Versus | The LT zip | A ground line at the wind-up, 2 flat copies at 35% strength and two streak bands at 30% and 22%. One copy with reduced motion |

The Versus zip effects never run in Pile-On: every press there goes to the pack's own lunge. If Orb was playing Pile-On (they were on 14 December; I don't know about the 15th), their "zips" had only the thin outline.

How fast it is: a Pile-On lunge covers about 0.9 body heights a tick, after a 6 or 10 tick wind-up, and a short one is over in 3 ticks (0.05 s). A Versus zip goes in 6 to 10 ticks.

## Three options

Each builds on the one before. All keep your body drawn on every tick, stay in your lane colour, sit behind the fighters, and pop off in hard steps instead of fading. No full-screen effect and no marker.

| | A. Trails | B. Cel smear (my pick) | C. The world answers |
| :--- | :--- | :--- | :--- |
| Orb sees | 3 solid copies of the pose you actually had, strung along the path, popping off back to front. A hard tapered tracer from where you left to where you are, pulled into you after you arrive | A, plus your body stretched in flight, hard speed lines running with you, a burst where you took off and a sharp stop where you arrive | B, plus a furrow and dust torn up along a low path, a ring punched in the air high up, and rubble kicked off at the stop |
| Covers | Lunge, zip, dodge, rush | The same | The same, plus heavy knock-aways |
| Needs | VFX. Animation keeps recent poses during any rush (today only during a styled blow) | VFX, and new travel poses from Animation | VFX, Animation, World for the ground marks |
| Size | Small: one VFX patch and a small Animation one | Medium: about two patches each | Large |
| Running cost | About 25 flat shapes a mover, in a draw call that already exists | About 50 | Hundreds of particles; needs a browser timing |
| Risk | Speed reads, but the body still looks like it slides | Poses must read at small size | Clutter in Pile-On, against the stand-in's rule that whatever moves near you is doing something to you |

**Impact frames.** I'd leave the full-screen kind out: it is a flash, reduced flashing is on by default so most players wouldn't see it, and Orb didn't pick it when it was offered before. A hard-edged 2-tick burst shape at the contact does the job and fits inside B.

**Who gets them.** Your own fighter and the rival. Pack bodies keep their arrival streak and get nothing new.

## Wanted from Animation (B)

- One stretched travel pose each for speed, tech and heavy, on from the first travel tick, snapping into the arrival pose with no blend.
- A take-off crouch inside the existing wind-up, and a braced stop on arrival.
- The last few solved poses kept during any lunge or rush, so the copies are real poses.

## Should the zip's speed change?

Not yet. Put the effects on first and let Orb judge the same speed with them. If it is still too fast, the cheapest change is to raise the Pile-On lunge's shortest flight from 3 ticks to 5 or 6, which slows only the lunges too short to see. Holding the two bodies still a little longer at contact helps more than slowing the travel. Both are Game Design and Encounter's call.

## When built

Each option takes the look gate (side by side on a real lunge in both Pile-On and Versus), both flash modes and the ghost limit of 5 a fighter.
