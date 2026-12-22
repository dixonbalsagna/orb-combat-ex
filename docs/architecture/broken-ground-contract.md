# The contract for broken ground (Simulation, 2026-12-21)

Stream 7 of `docs/ep/proposals/planet-and-ground.md`. It stands on World's `docs/world/planet-with-bones.md` section 1, and now holds the EP's rulings, Netcode's read (`docs/net/broken-ground-online.md`), Combat's `docs/combat/blows-on-ground.md` and Animation's ledge questions. **Paper only: nothing here is built or run.** Costs come from kept records or arithmetic and are rough; a busy PC measured most of them.

## The rule everything follows from

**The ground at a point is a function of the planet, the settings and the list of damage records. Nothing else.** Not where the fight, the camera or a player is, and not what's loaded or cached. Two shorter rules follow:

1. **Store what happened; work out what's there.** A record holds the blow. The material, the layers and the climate are recomputed from the place.
2. **Ground changes shape only when a blow or a slide lands there:** on that tick, and in the quarter second after while it opens (section 4a). No tidying, merging or loading ever changes it.

## 1. What a record holds

**Today** (`sim/world/store.gd`): 16 numbers a record, append-only, on planet points, so it stays put when the line turns.

| Kind | Holds, after the kind | Not held |
| :--- | :--- | :--- |
| Crater | point, radius, depth, rim, energy, time, special, cause (impact, beam, power-up, other), owner, material (always 0), repeat count, water level, superseded | the blow's direction and speed; the wall steepness it was dug with |
| Scorch | point, half width, groove depth, burn, time, owner | direction, energy |
| Crack, trench | two points, strength or depth, width, time, owner | speed, energy; direction only as start to end |
| Heap | point, radius, height, time (a trial row) | what fell, and which way |
| Scar, merge | laid out, never written | |

**Missing, for ground that breaks by its material:**

| Field | Why | Proposal |
| :--- | :--- | :--- |
| **Direction of the blow** | slabs thrown downrange, a gouge's lip, debris | the travel direction as a unit vector in planet space (3 numbers; no local "north" to go wrong at a pole) |
| **Force at landing** | how far the ground breaks up; only craters have any | 2 numbers: a drag (a skid, a trench, a beam's cut) has one at each end, a single blow uses the first |
| **What touched** | a stomp and a slam come down with the same force and angle; nothing else tells them apart | 1 number: feet, body, beam, shot or blast |
| **Order** | the ground depends on it (section 3) | the record's place in the list. No record is ever moved or edited |
| **Seed** | cracks and pieces must look the same on every PC | **not stored**: a keyed hash of the match seed and the record's own kind, point, time and owner. No draw from `S.rng`, and it doesn't change if an earlier record does |

- **Keep the new numbers in a second array beside the store** (6 a record: direction 3, force 2, what touched 1), present and hashed only with the switch on (ruled). Today's records, hashes and golden then don't move. About 0.75 MiB more at the cap.
- **No number for tier:** force already has it (ruled).
- **Worked out from the place, never stored:** the material at any depth and the beds (`WorldBones.matAt`, `bedAt`), wetness, soil and frost depth, the water table, climate, the slope as generated, built ground.
- **Already stored as numbers, because they depended on the moment:** the depth after its cap, wall settling, heap height, water level, repeat count. Keep that habit: anything decided from earlier damage is decided when the record is written.
- **The exposed material** is the material of the column at the ground's present height. It needs no "last wins" rule: it follows from the height.
- **A slide** (World's `letGo`, park 5) is a new record kind: point, half width, downhill direction, cut depth, time, who caused it, the material, and the energy. **It lays ground at its foot, never more than it cut, as part of the same one record** (ruled), so the cut and the heap can't come apart. It comes with one event carrying the same numbers, for the picture and sound.

### What the simulation does with the bones at a crater

The simulation reads about 30 columns at a blow, the centre and a fixed ring (0.4 ms at any size: `docs/perf/planet-ground-budget.md`, arithmetic, not timed). Never the whole footprint.

- **One material for the crater: the centre's.** It goes in the record's material slot (it exists, and is 0 today), and whatever it changes about depth, rim or wall is applied as the record is written. A height read never calls the bones.
- **The ring doesn't change the crater's shape.** It answers two questions: does the rim let go there (each slide is its own record), and does water get in. So a crater has no sectors. Where the ground differs round the rim, it's because a record says so.
- **The picture colours and breaks the wall from its own reads** of the bones, column by column. They're pure, so it needs no sectors from the simulation.
- **Ledges are real and can be stood on.** They come from the block grid (section 4a), which works from the beds at each place, not from this one material.

### One gate: barred landmarks (Legal, `docs/legal/planet-and-ground.md` section 4)

**No slide, slab, sinking ground or flood may crack, move or topple a barred landmark** (a school, hospital or place of worship; `WorldSettle.noTarget`, today the hill chapel). It's checked in one place so no stream can forget it.

- **Where:** in the store's single append (`WorldStore._push`), which every record goes through. Each kind states in one table whether it moves or breaks ground or raises water, and how far it reaches. **A kind with no row in the table can't be written.**
- **The rule:** such a record whose reach meets a barred building's footprint (plus one 128-unit cell, on planet points, so a turning line changes nothing) **is not written, and sends no event.** The whole record is refused, not trimmed.
- **A refusal is its own answer.** Today "not added" means "the store is full", and callers then write to the strip instead. A refused record must never fall back that way.
- **Ground or water only changes through a record,** so nothing gets round the gate. That includes floods: the water step must not raise water onto a barred footprint by itself.
- **The picture uses the same list:** no piece, slab, crack or flood is drawn striking or burying a barred building.
- **People:** no record holds, moves or buries a bystander. They get clear.
- **Craters, trenches and scorches** keep today's rule (the barred building takes no damage from them, RL-242).
- **Check:** for every kind in the table, one record aimed at the chapel is refused and the heights, water and building under it are bit-identical; with the gate switched off, the check fails.

## 2. Limits

**What a long fight leaves** (kept records):
- A minute of AI fighting: 7 to 187 records, about 44 on average (an older build).
- One long run: 118 at minute 1, 2,280 at minute 11 (`docs/perf/late-ticks-2026-11-07.md`).
- **Scorch is most of it:** 1,993 of 2,305 in one 40,000-tick run.
- A record is 128 bytes; the cap is 16,384 (2 MiB). At that rate the cap is about 80 minutes away (rough), sooner once slides and breaking add records.

**At the cap today** the store refuses: a crater, scorch or trench falls back to a strip write, which **the planet doesn't remember**, and a crack is lost. Nothing merges.

**What a read costs** grows with the records in its 1,024-unit box, not with the total: with 37, 72 and 363 records in the fullest box, a height read is about 10, 17 and 35 µs (`docs/world/pending/store-batch/README.md`). After a blow, the remembered columns it reaches are read again; a very big crater reaches the whole ring (about 30 ms, Performance's estimate).

**The rule for merging:**
- **Nothing merges on its own.** A record may be dropped or skipped only when it changes no read at all (a crater already superseded, a heap a later bowl removed, a scorch inside a newer, stronger one), and a check proves the probes are bit-identical.
- **Anything that loses detail happens only as part of a new blow on that spot:** the new crater supersedes older records **wholly inside its own reach**. The supersede slot and the repeat count exist today (the repeats switch is off).
- **A budget per box,** say 256 live records (rough). Past it, a new scorch or crack that a record already covers isn't written, and a new crater absorbs what it covers. **A crater is never refused.**
- **At the total cap the same two answers apply.** The strip fallback goes: it forgets.
- **Cut scorch first,** before raising the cap: one record a stretch of beam rather than one a sample. Measure, then decide the cap.

## 3. Order and overlap

**Today:** craters' bowls add up, grooves take the deepest, lips, cracks and burns the largest. Order also matters, both in reads (no rim inside an older bowl with cut-only on; a later bowl removes a heap) and in what gets written (the depth cap, wall settling, heap height, water).

**The rule:** **two machines have the same ground when they hold the same list.** The list is in the order the simulation wrote it: by tick, and within a tick by the order the simulation steps bodies and shots. A record is never edited after it's written, so a rollback is **a cut back to the list's length at the restored tick**, and the re-run writes the rest again.

**The check** (`ground_order_check`, to build with the first record change): three blows on one spot, (a) in one tick, (b) a few ticks apart, (c) from the two players, run **in two processes, one of which has played another planet first**, with rollbacks of **1 to 20 ticks** forced across them, and one mispredicted input that moves the second blow's tick.

- After every rollback and after confirmation, both hold records of **the same length and bytes**, and the same hash and block grid.
- Height, crack, burn and rubble at fixed probes (every 32 units across the footprint, plus random planet points) are bit-identical on both, **and equal to a fresh run** of the confirmed inputs from tick 0.
- Every memo, index and cache cleared, and the probes read in reverse order: the same values.
- Cases (Netcode): a rollback with a slide half through its queue, a refused barred record, the store full, the box budget, the line turning between blows, a second match, the intro's swap.
- **The check must be able to fail:** swap two records, don't shorten the array on restore, or skip the cache's invalidation, and it does.

## 4. A finer lattice near the fight

**Today** the simulation reads the ground on 128-unit nodes, with 32-unit sub-nodes in creased cells (a property of the place), and the coarser 512-unit bake in far reads (chosen by the code that asks, never by what's ready). Its own columns are 32 units. **Smooth damage needs no lattice:** bowls and grooves are exact shapes, evaluated at the point asked. **Broken blocks do** (4a).

**The rule:** **"near the fight" may decide what's prepared or drawn, never what a read returns.** A lattice that follows the fight would move the ground under things as the fight moves on.

- **May follow the fight:** the picture's tiles, pieces and grooves, and warming memos ahead of time.
- **Must never depend on being loaded:** height, slope, material, water, solidity, or anything a record stores.
- **If the simulation is to read finer ground,** the generator chooses the places (as creases today), for every reader, always.
- **Cost:** a cold 128-unit node is about 48 µs. Refining a cell to 32 units reads up to 16 times the nodes there (about 0.8 ms a cold cell), so refinement must stay rare. The sub-node cache is capped at about 37 MiB.
- **Don't make the columns finer than 32 units:** the strip's arrays, the water step (already 20 to 45 ms cold) and every snapshot grow with them.

**Check:** one seeded match warmed everywhere and one cold with small budgets give the same hashes; a point read before and after the fight leaves it is the same.

### 4a. The block grid (ruled)

**The match never runs the block rule at a point a body asks about.** When a blow lands, the rule runs once over the blow's footprint into a small grid. The simulation reads that grid, and the picture builds its standable ground from the same one.

- **Shape:** World's 128-unit planet cells, each cut into 32-unit cells (4 x 4), the simulation's own column width. A cell the blow changed is flat and holds a height and a surface material (4 bytes); a cell it didn't says so, and the read there is today's smooth ground, so a hillside doesn't turn into stairs. A ledge is a step between cells. Only ground that breaks in blocks or plates needs it.
- **Always from the whole list:** a cell group is rewritten from the planet plus every record reaching it, never as old grid plus new blow. So the same list gives the same grid, and Research's order test still holds (`research/planet-ground/ORDER.md`).
- **Footprint:** the hole and its tipped edge, about 1.6 radii, all the way round: the line can turn, so it isn't only the fighters' lane.
- **No riser over 0.8 bh, and the rule has to see to it** (Game Design, `ground-that-breaks.md` 1.5). Research's beds run to about 1.4 bh, and World's `bed` may be 400 units, so a thick bed is split into treads.
- **Where it lives:** an object of World's on the match state, never a static (two matches in one process). It's derived, so it isn't in the state hash; a check rebuilds it from the records and compares bytes.
- **It opens over 15 ticks, from the centre out,** as the picture already does. Each cell group has a due tick from its distance, and the ground at a tick is the records that are due there: a function of the list and the tick, not of how busy the PC is. The cost is spread, and the body that struck rides the floor down.
- **Rollback:** each rewrite keeps the old cells, filed under its tick (a journal 20 ticks deep). A restore to a tick puts back every rewrite made after it (the opening writes on later ticks than its record), so **the snapshot carries nothing more**. The cells taken out are kept, filed under a hash of the records that made them, so the re-run finds them instead of working them out again.
- **Rejoin:** nothing is sent. Replayed inputs write the records, which build the grid. From records alone, each damaged group is built once (about 1 s for 100,000 cells).

**Size and time of one blow, by estimate.** 10 µs a cell in GDScript (could be 5 to 25: Research's JavaScript takes 1.4 to 3 µs a point). Game Design's full hits.

| Cell | Tier 1 (radius 285) | a tick over 15 | Tier 4 (radius 765) | a tick over 15 |
| :--- | :--- | ---: | :--- | ---: |
| **32** | 640 cells, 3 KB, 6 ms | 0.4 ms | 4,600 cells, 18 KB, 46 ms | **3 ms** |
| 16 | 2,600 cells, 10 KB, 26 ms | 1.7 ms | 18,400 cells, 74 KB, 185 ms | 12 ms |
| 8 | 10,200 cells, 41 KB, 100 ms | 7 ms | 73,500 cells, 290 KB, 740 ms | 49 ms |

- **32 units is the answer.** 16 only fits the low tiers, and 8 doesn't fit at all. At 32 a block's edge can sit 16 units from where the rule has it, inside the quarter body (19) allowed.
- **Even at 32 it can't be done in the blow's tick** at tier 4; the opening is what makes it affordable.
- **A whole fight** (say 50 tier-4 hits side by side) is about 0.9 MB, so nothing need be dropped.
- **Too big for it:** a two-beam burst (radius up to 1,725: about 0.25 s, so open it over 30 ticks, still a heavy 8 ms a tick) and the meteor (6,100: about 3 s). **The meteor gets no blocks:** a smooth floor.
- **A read** in the grid is a lookup, about 1 µs or less, cheaper than today's sum over records (10 to 35 µs).
- **If the measured cost is far worse:** keeping one verdict a block and finding the block at each read costs about 0.25 ms a tick and little at the blow, but the simulation and picture would each work it out. Not proposed.

## 5. What feet and landings need

**The simulation answers, from records, the planet and the block grid:** the height; the slope over ±32 units; the surface (what the bones say at that height, or rubble or paving on top); water; whether it's solid. Every landing, skid, bounce and footing already reads these; nothing reads cracks, and there are no loose resting pieces.

**The picture:**
- **Never writes any of it.** `render/` and `ui/` write no sim state today; the determinism check guards that.
- **May add only what can't be stood on:** in the fighters' band, within about 8 units of the simulation's ground (a proposal; a fighter is 75 tall). **A groove one could stand in, or a slab one would trip on, is a record first.** Outside the band it's free.
- **Loose pieces are never solid,** so in the fighters' band they're under a quarter body (19 units) tall. The tipped slabs of a crater's edge are part of the rule, so they're in the grid and solid.

**Where picture and sim already differ:** the drawn mesh (128-unit nodes) sits up to 50 units low on steep slopes against the 32-unit columns (the body is drawn shifted to match), and a new smooth crater opens over a quarter second while the simulation has it at once (with the block grid the two open together). Grooves and slabs as planned (G1c, G1d) are not solid; a slab that can be stood on comes from the grid instead. The first of these is already past the 8 units: Rendering's to close before feet on broken ground are judged.

### 5a. Steps, climbs and skids

**A fighter pushing sideways steps up 0.8 of a body without stopping: yes, today** (read from the code, not run). The floor is a clamp (`floorFor`, `sim/core/fighter.gd`), so he goes up **any** height in one tick, a cliff included.

**The lift over about 8 ticks** (Animation): cap how fast the floor raises a free or locked fighter, for a step of 0.8 bh or less, at **the distance he moved or 7.5 units a tick, whichever is more.** Slopes up to 45° are followed exactly, so a stair of ledges never leaves him behind. One ledge takes 8 ticks at a walk (450 units a second or less) and fewer the faster he goes. It's the same shape as the water floor's eased rise.

- **This is the cheaper and safer of the two.** No new state: his height is the progress, so the snapshot, hash and rollback don't change. The picture knows he's climbing because he is below the ground under him. A "climbing" state would need new hashed fields and a rule for every verb.
- **Hit half way up:** he is put on the floor where the launch, drop or juggle starts, then launched from there. Without that line, a launched body below the ground lands at once. The pop (under 0.8 bh) is under the hit.
- During those ticks his legs overlap the block's corner; the step pose (lead foot on top) is what covers it.
- Behind the block grid's switch, so today's matches don't move.
- **Over 0.8 bh stays as today** until Game Design says a tall face should stop a walking fighter. A rush rides over steps as today: it's a dash.

**A skid that slows into a tumble sends no `land` event: right** (read, not run). `sim/world/contact.gd` turns it into a tumble with no event, both when it slows and at the journey's cap. It isn't one line in the simulation: a contact event also pays damage, counts as a contact and sounds as a landing. The state already says it (the fighter's `tumbleT` is 0 or more while tumbling), so Animation can start the pose when it turns: a few lines in `render/anim`, no simulation change. After the copy.

**A skid's wall read over two body heights** (World, `docs/world/pending/wall-span`, read, not run): sound for determinism. The reads are pure, the planner uses the same rule, and without the key nothing changes. Three things before it meets blocks:

1. **Cap the step itself.** A rise is also a wall if it's over 1.5 bh at once. Otherwise a thin tall slab (narrower than 150 units) passes the far test and is climbed whole in one tick.
2. **Skids will hop at the foot of most ledges.** The lift off the ground takes its slope from the next 32 units, so it reads a riser he hasn't reached and throws him up (three times as hard near a crater's lip). Take that slope over the distance covered this tick.
3. **Its one-tick climb pops,** as a walker's does. A skid is fast and it reads as a hop; judge it in the toy before easing it.

## 6. World's three claims

| Claim | Read |
| :--- | :--- |
| **A column is bit-identical on every PC** | **Holds, on four conditions.** The generator is float64 with its own trig and power, integer lattice noise whose memo keeps full floats, no `Vector3`. (1) The column is computed at **its cell's own point, never the asking point**: otherwise the first asker decides it, and a cache survives a rollback. (2) Always at **full detail**: a coarse read drops octaves through a global (`planet.gd` `_octOff`). (3) With the planet's **own generation and dials** in force: both are globals. (4) **"No shared scratch" isn't true of today's functions:** the noise memo, the climate read (`_cT`, `_cM`) and the planet object (`outH`, `outF`) are scratch. That's safe on one thread; a worker needs its own planet object or clean versions |
| **The cell cache stays out of sim state while the sim reads `letGo` and `repose`** | **Sound, given 1 to 3.** The planet object is already kept by seed, generation, size and dials, so a cache on it can't carry into another setup. Which cells are dropped first doesn't matter if every value is pure |
| **8 to 15 µs a fresh column** | **Fine for bodies:** at most about one new cell a body a tick, under 0.2 ms with 13 bodies, against a tick of about 2 ms. **Not for area sweeps:** a slope check over a crater's footprint is about 70 cells at radius 600 (1 ms) and 13,000 at radius 8,320 (0.2 s). `letGo` sweeps must do **a set number of cells a tick from a queue in sim state** (never a time budget), or look only along the rim |

**Also:** `WorldBones.over(S, x, z)` takes strip coordinates, but records are planet points and the line turns. It needs a planet-point form.

## 7. For Netcode

- **Hash:** the state hash takes the store's count and a running hash of every number (the new array joins it with its switch). The bones data joins the match hash when on. Nothing derived is hashed or sent.
- **Rollback size:** a snapshot copies the whole array today, up to 2 MiB (plus 0.75 with the new numbers). Because records are never edited, **a snapshot needs only the count and the hash**. A restore **shortens both arrays**, not only the count, and should take out just the removed records' reach (`cutTo(n)`), not rebuild from every record. While an intro runs (it swaps two craters) the whole array is kept.
- **Every cache of the ground keys on count and hash,** never count alone: after a rollback the count comes back with other records.
- **State outside the records** (the slide queue, a per-box budget) is in the snapshot and the state hash.
- **A gap today:** `data/biomes/craters.json` isn't in the match hash. It goes into `SimReplay.dataHash` (a small park of mine, after the copy).
- **A joining player** (not built today): the records are **not enough** to rebuild the ground. Some damage is written to the strip only (the slide's berm, heaps and rubble with heap records off), and water, buildings and trees are their own state. Either those become records, or a joiner is sent them too.

## Open, for Game Design

1. **Should a face taller than 0.8 bh stop a walking fighter?** Today it lifts him up it.
2. **The meteor without blocks, and bursts opening over half a second.**
