# A caught beam, drawn in two (B2)

VFX's part of Rendering's look gate on B2 (docs/rendering/pending/b2-look/, point 3), against the ruling of 21 December (docs/design/co-op-setups.md 12.3: a caught beam pours until the answer fires). **Status: patch written in scratch, not run, not parked.**

## What's drawn

| Part | Look |
|---|---|
| **What stops at the answerer** | the beam as it is, from the shooter's hands to just inside the answerer's body, pouring. The touch spray that's already there does the pressing. No travelling head on this end |
| **What had already gone past** | its own length, starting where the first piece past the catch is, so there is clear air between it and the answerer. It keeps the beam's head on its true front, and thins as it draws away, to 0.6 of the width over 700 units. It never thins to nothing, since the sim can still hit with it |
| **Neither** (nothing had passed: the answer was pressed before the front arrived) | the first part alone |

No fade and nothing new that flashes: the same three prisms, one of them narrower.

## Switch

None of its own. It reads the sim's `Beam.catchS`, which exists only with Simulation's catch and is set only while `beamPlays.space.answer.enabled` is on. Without it the beam is drawn exactly as on main. The ground scar reads the chain unparted.

## Three things for others

1. **The sim still joins the two parts.** `SimBeamSeg.dist` links any two pieces emitted one after the other, so the gap from the catch to the part gone past still counts as beam. In a one-on-one only the answerer can stand there, and their damage is capped. With a third body in reach, the sim and the picture would disagree. For Encounter and Simulation: part the chain at the catch there too.
2. **The part gone past goes in one frame when the clash starts,** because `SimBeamSeg.clip` drops every piece past the meeting point. It happens under the clash's own burst. If the pictures show it as a pop, VFX can run it out over 0.2 s.
3. **On a release** (let go, or the wait runs out) the catch is cleared and the chain is one beam again, through the answerer, which is what the sim then has.

## Not covered here

Rendering's two points (a caught beam stays at full strength while it waits; the clash takes over beams that are already lit) and Encounter's (the pour is held).
