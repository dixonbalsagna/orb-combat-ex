# The carried body: a felled enemy flies on in a flight slot (Animation, 2026-12-11)

With fall flight on (`data/fight/horde.json` `flight.enabled`, off on main), a felled Pile-On body moves from its place to a flight slot and the slot numbers swap (cue `horde_carry`; `docs/sim/fall-flight-api.md`). The picture must stay the same launched body.

## What holds by itself

The animator keys a body's pose and state to its fighter object, and the object is what moves. So the fall, its limp pose, its ragdoll and its facing run on with nothing restarted.

## The two states swap

The sim swaps two fighter objects between the slots, so the animator's two states have swapped with them: nothing is copied, dropped or restarted. The handover runs before anything of that tick is read. This matters on a tick where a body lands in a flight slot and another is carried into the same slot: the sim renames the old landing to the place, and each body still has its own state (Audio's find).

## What went by slot number, now handled

- **The new slot's view** skips writing bones when it already holds the body's version number. Each body counts its own, so the numbers can collide and show another body's pose for a frame. On `horde_carry` both bodies' versions are put past either's (`RenderAnim.horde_carry`).
- **A strike's remembered target** was a slot number. It is now the body itself, or the hand would aim at whatever sat in the old slot.
- **"Who is my opponent"** goes by the distance along the ground, and a free flight slot is parked straight over the spot it landed on. With fall flight on, away bodies are passed over.
- `AnimFighter.slot` stays as built. It only seeds small variations; a body's place in the list is always read live.

With the switch off, nothing changes.

## Checks (`anim_check`, "horde carry")

The real carry: `DirHorde._fell` (Encounter's GB-019 wiring) carries the body into the seat's flight slot and refills the place. The same fall with `DirHorde.noCarryForTests` is the left-in-place run.

- Nine slots; the felled body is carried and flies.
- Same body and state, and its bones match the same fall left in its place (worst 0.005 rad over 45 ticks).
- The new slot's view writes its bones from the first frame, with the version collision planted.
- The place refills, and a parked flight slot is never the seat's opponent.
- A landing and a carry into the same slot on one tick: the sim names the landing by the place, the two states swap with both falls running on, and the flight slot's view writes the new body's bones.
- Repeated carries over 700 ticks (a landed slot is freed): all nine solved each frame, no bad numbers.

With the handover removed, the rows on the fall, the view and the opponent fail, and so do the same-tick swap and view rows.

## Not covered

- What Rendering holds by slot (the view's eased position, spin, trail) is Rendering's side of the same cue.
