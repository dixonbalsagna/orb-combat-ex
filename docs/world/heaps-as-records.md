# P2: rubble heaps as planet records (World's scope, 2026-12-18)

A scope, not a build. Nothing has changed.

## The fault it fixes

On a planet world the ground is the planet's field and the store's records, **plus the strip's `S.deform`** (`WorldTerrain.groundY`, `sim/world/terrain.gd:458`). A fallen house writes its heap into the strip (`WorldStructures._heapRow`: `S.deform` and `S.rubble`, by column). The turntable turns the line and never moves those columns (`sim/core/swing.gd` doesn't touch them). So after a course turn **the house moves with the planet and its heap stays on the line**, over other ground: at d units from the pivot and a turn of θ, about 2·d·sin(θ/2) apart (some 2,600 units for d = 5,000 and 30 degrees). It is the roads' fault again, this time in the ground itself. I read it from the code; I have not staged it in a match.

In a default match on main's data, heaps are the only thing still written to the strip on a planet (craters and trenches go to the store; the aftermaths, craters by material and skates are off).

## What already exists

`WorldStore` has the record: `KIND_HEAP`, a cone at a planet point, `height x (1 - u^2)^2`, held to a slope of 1 in 1 (`addHeap`). The grid, the hash, replays, rollback, the picture's ground tiles and the landmarks cache already handle it. **Nothing writes one.**

## The change (on a planet world with the store live; the hand-made world keeps the strip)

1. **A fallen house lays a record** at its planet point: radius from its width on the ground (the map width x cos of its angle from the first line; a far house is wider on the map than it is), height as now (the same cap inside a fresh bowl). The heap is then round, in the ground, where the house stood.
2. **Standing neighbours are not lifted:** the radius is clipped to the gap to the nearest standing building.
3. **Overlapping heaps take the taller, not the sum,** so a fallen block never stacks into a spike (the strip does this today by relaxing to the slope).
4. **A later dig removes the heap** inside its bowl (a newer crater's bowl reads older heaps as nothing), as the strip dig does.
5. **"Is this rubble?"** becomes a store read, for the surface class and the landing kinds (`contact.gd` reads `S.rubble` in three places).
6. **A switch**, `craters.json` `globe.heapRecords`, off on main, on in Orb's state by a trial row, in the replay's data hash when on. No golden moves on main.

## What it needs from others

- **Rendering:** the heap's shape arrives by itself (the tiles carry it). Its **brown rubble colour and its drawing in depth** read `S.rubble` by column (`render/core/ground_field.gd`, `ground.gdshaderinc` `heap_at`); they would read the records instead. The ground's mark table is the natural carrier. Without this part, heaps would be the right shape in the ground's own colour.
- **Orb (a look):** round mounds where houses stood, instead of strips running back. That is what `docs/world/ridges.md` asked for, so it also closes the ridges for good on planets.
- **Simulation:** nothing, as far as I can see. `S.rubble` stays for the hand-made world.

## Risks

- **Ground reads in a flattened town get slower.** The sim reads every record in a 1,024-unit box; a levelled block could put dozens of heaps in one. Before building I would measure a town with every house down. The ways out: the sim reads through the short list the picture already uses (proved bit for bit), or neighbouring heaps are laid as one.
- **The rubble's shape changes under feet:** a round cone instead of a smoothed strip, so skids and landings in ruins play a little differently with the switch on.
- **Buildings in the back rows** leave heaps too (today only rows 0 and 1 reach the ground). More ruins to walk over; I would keep them, since they are where the house was.

## Order

1. A probe: a town flattened, ground reads timed with and without the records.
2. World's park (points 1 to 6 with its check).
3. Rendering's colour and depth drawing, with the look gate.

**One question for the EP:** should the back rows' houses leave heaps (my recommendation: yes), or only rows 0 and 1 as today?

## When is a heap's size known? (answer to VFX's skyscraper plan, 2026-12-21; read from `WorldStructures._heapRecord`, main 9d7431f2a)

- **A heap is one record, laid once, at the tick the building falls, and it never grows.** `_heap` runs inside the collapse (`damageBuilding` with hp spent), before the `building_fall` cue is emitted, so the record and the cue are the same tick. Nothing adds to it afterwards. Heaps that overlap take the taller, not the sum (`WorldStore._tallest`); a later crater can remove one (`HEAP_DUG`); that is all.
- **Its size is fixed at that tick, not before.** Radius = `RUBBLE_SPILL x w x mapCos`, then cut back to the gap to the nearest standing building (so a neighbour is never lifted); crest = `clamp(0.06 x h, 0.5 BH, 4 BH)`, held to the slope cap `0.6 x radius / 1.54`, and low inside a fresh bowl; no heap at all if the radius is under 0.5 BH. The neighbours and the bowl are the state at the fall tick.
- **So at a body's first meeting with a building the size is not known** (the building may take several hits; its neighbours may fall first). It is known **at the meeting that brings it down**, the same tick.
- **What the cue carries today:** `building_fall` has `rubble` (the crest) and the building's `w`, `x`, `z`; not the radius. A picture can compute an upper bound before the fall as a pure function of the building (`w x mapCos` and the capped crest), and the exact crest from the cue at the fall.
- **The cue names the radius (`rubbleR`, 2026-12-21).** `building_fall` carries `rubbleR`, the radius of the record just laid, in units **on the ground** (a strip-map width is this divided by the cosine of the building's angle from the first line). With `rubble` (the crest) it is the whole cone, `rubble x (1 - u^2)^2` for u = distance / rubbleR, so thrown pieces can take their slots from the cue alone. It is 0 when no record was laid: the switch off or fighters in depth (the strip path), a radius under 0.5 BH, or a full store; a picture then falls back to its envelope. It is not hashed and no golden moves.
