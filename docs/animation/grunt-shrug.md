# A grunt shrugs a light (Animation, 2026-12-11)

Game Design's GB-020 (`docs/design/rulings-2026-12-11.md` section 2): a winding bruiser or speedster shrugs a light or a bolt. The blow lands, the wind-up is not spoiled, and the swing comes. Nothing on the fighter glows or is marked, so the body has to say it.

## What it shows

- **The absorb:** the chest curls into the blow, the chin tucks, the knees give and the hips press toward it, then it springs back. 14 ticks, up in 2, out over the last 6.
- **Added to the wind-up,** not replacing it: the cocked arm, the twist and the timing stay, so the tell is still the tell.
- **No flinch:** the blow's hit reaction (flinch pose, ragdoll push, shake) is held back for that blow only.
- The speedster, already crouched, takes 0.65 of it. Reduce motion leaves it whole (it is what the player must read). A reel or a fall ends it. A second shrugged light starts it again.
- Data: `data/anim/horde.json` `shrug`. Render only.

## The hook (agreed through the EP, 2026-12-11; Encounter's side, not built here)

On a shrug the sim sends the cue `horde_shrug` (actor the grunt; text `light` or `shot`; source `bruiser` or `speedster`). The grunt stays in its wind-up (horde phase 3) with its blow's due tick kept, and the blow comes on time. The blow's damage event still fires, on the same tick. It is never sent for fodder, for a medium, a heavy or a charged shot, or for a blow that fells.

The animator reads only the cue (its actor and tick). Without it nothing changes, so the pose is behind Encounter's own switch.

## Checks (`anim_check`, "grunt shrug")

The blow and the cue are handed to the animator as the sim would send them, since the sim does not send them yet.

- The head drops at least 8 units (bruiser) or 6 (speedster) against the same wind-up unhit, also under Reduce motion.
- No reaction is added for a shrugged blow; the same blow without the cue adds one.
- The wind-up's phases are unchanged and the body is back on the unhit run's pose afterwards.
- No new joint-limit violation. With the horde poses off, the cue does nothing.

## Not covered

- Rendering's white hit tint still plays on the grunt, since the blow does land. If a shrug should not tint, that is Rendering's one line on the same cue.
- No sound of its own (Audio's, on the same cue, if wanted).
