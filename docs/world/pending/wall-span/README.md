# A skid reads a wall over two body heights, off

World, 21 December 2026. **Status: written, not yet run.** For Simulation to read, after Orb's copy. Game Design's finding: `docs/design/ground-that-breaks.md` section 1.4.

**The fault.** `WorldContact.stepContact` stops a skidding body at ground steeper than 45° (`leave.wall` 1.0) read over the one step it is about to take. A ledge or a short steep edge is enough, so stepped crater walls would turn every ramp into a wall.

**The change** (`sim/world/contact.gd`, one function, `isWall`): a rise stops him only if it is steeper than the rule **here** and still steeper over `leave.wallSpan` units ahead. So a tall face stops him where it always did, and a short edge is torn through. With the span on, the slope that brakes and throws him is held to 45° too, or the edge he tears through would fire him straight up. The same rule serves the knock-back skate and the director's slide plan.

**The switch** is the key itself: `"wallSpan": 150` under `leave` in `data/biomes/contact.json`. Absent (as here), nothing changes and the data hash is what it was.

**For Simulation to weigh:** a body climbs a riser of up to about 1.5 body heights within one tick, which the picture will see as a jump in height; and `sim/director/launch.gd` reads `slideObstacle`, so its slide plans change with the switch on.

**Owed before landing:** `wall_span_check` and its `--negative-control`, the contact checks with the switch off, and a skid out of a crater watched with it on.
