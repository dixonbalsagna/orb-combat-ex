# The contract for broken ground (Simulation, 2026-12-21)

Stream 7 of `docs/ep/proposals/planet-and-ground.md`. It stands on World's `docs/world/planet-with-bones.md` section 1, and now holds the EP's rulings, Netcode's read (`docs/net/broken-ground-online.md`), Research's `research/planet-ground/BUDGET.md` and `ORDER.md`, Combat's `docs/combat/blows-on-ground.md` and Animation's ledge questions. **Paper only: nothing here is built or run.** Costs come from kept records or arithmetic and are rough; a busy PC measured most of them.

## The rule everything follows from

**The ground at a point is a function of the planet, the settings, the list of damage records and, for a quarter second after a crater, the tick. Nothing else.** Not where the fight, the camera or a player is, and not what's loaded or cached. Two shorter rules follow:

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
| **The tick written** | how far a hole has opened (section 4a). `S.T` can't say: it stops in hit-stop and is scaled | 1 number: `S.tick` (ruled) |
| **Order** | the ground depends on it (section 3) | the record's place in the list. No record is ever moved or edited |
| **Seed** | cracks and pieces must look the same on every PC | **not stored**: a keyed hash of the match seed and the record's own kind, point, time and owner. No draw from `S.rng`, and it doesn't change if an earlier record does |

- **Keep the new numbers in a second array beside the store** (7 a record: direction 3, force 2, what touched 1, tick 1), present only with the switch on and folded into the store's running hash (ruled). Today's records, hashes and golden then don't move. About 0.9 MiB more at the cap.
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

**The rule for merging and the cap:**
- **Nothing is ever taken out of the list or moved.** A record may be skipped by reads only where that changes no read, and a check proves it.
- **With the grid on, nothing supersedes.** A repeat blow is one more record and the depth limit acts on the total, so a corner only ever adds newer blows to what it holds. The supersede slot and the repeat growth stay for the switch off (World's).
- **Marks stop short of the cap.** Scorch and cracks are refused past 12,288, so the last 4,096 places are for craters, trenches and slides. (The 40,000-tick run had about 300 records that weren't scorch.)
- **A crater is refused only when all 16,384 are used** (not "never"): the same on every PC, since it depends on the list alone. The blow still hurts and sounds; it leaves no hole.
- **A budget per box,** say 256 (rough): past it, a new scorch or crack that a record already covers isn't written.
- **The strip fallback goes:** it forgets.
- **Cut scorch first,** before raising the cap: one record a stretch of beam rather than one a sample. Measure, then decide.

## 3. Order and overlap

**Today:** craters' bowls add up, grooves take the deepest, lips, cracks and burns the largest. Order also matters, both in reads (no rim inside an older bowl with cut-only on; a later bowl removes a heap) and in what gets written (the depth cap, wall settling, heap height, water).

**The rule:** **two machines have the same ground when they hold the same list at the same tick.** The list is in the order the simulation wrote it: by tick, and within a tick by the order the simulation steps bodies and shots. A record is never edited after it's written, so a rollback is **a cut back to the list's length at the restored tick**, and the re-run writes the rest again.

**The check** (`ground_order_check`, to build with the first record change): three blows on one spot, (a) in one tick, (b) a few ticks apart, (c) from the two players, run **in two processes, one of which has played another planet first**, with rollbacks of **1 to 20 ticks** forced across them, and one mispredicted input that moves the second blow's tick.

- After every rollback and after confirmation, both hold records of **the same length and bytes** and the same hash, and **a read of every corner and cell made so far gives what a fresh one gives**.
- Height, crack, burn and rubble at fixed probes (every 32 units across the footprint, plus random planet points) are bit-identical on both, **and equal to a fresh run** of the confirmed inputs from tick 0.
- Every memo, index and cache cleared, and the probes read in reverse order: the same values.
- Cases (Netcode): a rollback with a slide half through its queue; a restore part way through an opening with everything warm; a restore 30 ticks back, and into a new state; a refused barred record; marks at 12,288 and the store full; the box budget; the line turning between blows; a second match; the intro's swap.
- **Split the fold at every record** (the state kept up to it, the rest folded on) and compare bits with the whole fold.
- **The check must be able to fail:** swap two records, don't shorten the array on restore, skip the comparison with the opening tick, or keep a cell on less than it was made from, and it does.

## 4. A finer lattice near the fight

**Today** the simulation reads the ground on 128-unit nodes, with 32-unit sub-nodes in creased cells (a property of the place), and the coarser 512-unit bake in far reads (chosen by the code that asks, never by what's ready). Its own columns are 32 units. **Damage today needs no lattice:** bowls and grooves are exact shapes, evaluated at the point asked. With the grid on, every reader takes them from the shared 32-unit depth grid, and broken blocks sit on it (4a).

**The rule:** **"near the fight" may decide what's prepared or drawn, never what a read returns.** A lattice that follows the fight would move the ground under things as the fight moves on.

- **May follow the fight:** the picture's tiles, pieces and grooves, and warming memos ahead of time.
- **Must never depend on being loaded:** height, slope, material, water, solidity, or anything a record stores.
- **If the simulation is to read finer ground,** the generator chooses the places (as creases today), for every reader, always.
- **Cost:** a cold 128-unit node is about 48 µs. Refining a cell to 32 units reads up to 16 times the nodes there (about 0.8 ms a cold cell), so refinement must stay rare. The sub-node cache is capped at about 37 MiB.
- **Don't make the columns finer than 32 units:** the strip's arrays, the water step (already 20 to 45 ms cold) and every snapshot grow with them.

**Check:** one seeded match warmed everywhere and one cold with small budgets give the same hashes; a point read before and after the fight leaves it is the same.

### 4a. The block grid (ruled: made when first read)

**The match never works out broken ground that nothing reads.** A blow writes its record and nothing else. Two layers are made from the records, each the first time something reads it, and both are pure copies of them:

- **The depth grid** (ruled: one, shared by the match, the picture and every player). At each 32-unit corner the blows are folded in record order, in whole sixteenths of a unit: bowls add, grooves take the deepest, edges rise by the lab's rule, limits act on the total (Research, `research/planet-ground/ORDER.md`). The **smooth ground** is the planet's height with this applied, read between four corners. It's the rule, not a shortcut beside it. With the switch off, today's exact sum.
- **Block cells,** only on ground that breaks in blocks or plates: a 32-unit cell (World's 128-unit planet cell cut 4 x 4) with a height and a surface material, from the kind's rule: the healthy ground, and the depth here and at the block's middle. A cell no blow has changed reads as the smooth ground, so a hillside doesn't turn into stairs.
- **No riser over 0.8 bh** (ruled: the grid rule splits a thicker bed into treads).

**The opening: the hole is there at once, and the breaking opens.** Corners take a blow on its tick, so the match's smooth ground is the finished bowl, as today and as in Research's sketch. Each record holds the `S.tick` it was written on. A cell's **opening tick** is that plus up to 15, later the farther the cell is from the blow's middle, and the latest of these where blows overlap (craters only; grooves, cracks and slides act at once). Before it, the cell reads as the smooth ground; from it, as the block rule says. **Don't open the bowl itself in rings:** an unopened cell beside an opened one would be a temporary wall up to 4 bh tall at tier 4, and throw a body up it. This way they differ by a block at most; old broken ground under a new crater also reads smooth until it opens, under the dust. `S.tick` runs on through hit-stop; the picture uses the same rule.

**Does the 20-tick journal go? Yes, on four conditions.**

1. **A cell depends only on the planet and on what its read adds up:** never on another cell, on which cells exist, or on what it held before.
2. **Nothing kept is trusted unchecked.** A cell is kept with its opening tick and the stamps of every square its read touches (a block's middle can be in the next square). While those lists are unchanged, a read is a lookup and one comparison with `S.tick`; when one has changed, it's checked as under "A rewind" below. A stamp is the running hash after the square's last record, so **the store keeps the hash after each record, cut back with the records** (today it keeps only the newest).
3. **Nothing above the cell remembers a block height:** no column memo or director cache. The picture keeps its own, checked the same way (stamp and tick, never count).
4. **The caches belong to the match state,** are emptied at a new match, and are `skip` in `SimState.SNAPSHOT` (a state restored into starts with none), or every LAN save copies a few MB.

Then **a restore has nothing to undo.** `cutTo(n)` shortens the store's lists, whatever is stale fails its check when next read, and a restore that only goes back in time is handled by the comparison with `S.tick`. Dropping the cells under the removed records is only tidying. **Netcode's stale-cache fault goes too:** smooth reads depend on the list alone, so memos keyed on count and hash stay right, and the one thing that changes with the tick is compared at every block read.

**Who may ask for a block** is fixed in the code, never by what happens to be made:

| Reader | Reads |
| :--- | :--- |
| A body's floor, skid and footing; a shot touching down | block cells |
| The picture | the same rule into **its own** cache, in its own frame time, middle outward |
| Planners, flight predictors, slide look-ahead, water, settling, a crater's ring of reads | **the smooth grid only** |

**The most cells one tick can be made to build** (from reading the code; not counted in a run):

- **If planners could ask:** a flight predictor reads at every step, up to 300, and one launch decision tries 8 flights or more, each with its own path in depth. Only the damaged ground they cross would bound it: thousands of cells, 100 ms or more in one tick.
- **With the table above: about 250,** about 6 ms at 25 µs a cell with its corners. That's 13 bodies (a Pile-On's first wave) at 10 cells each, though a very fast one crosses only 3 or 4 a tick, and 32 shots (the cap) at 3. Ordinarily it's a handful, since a made cell is kept.
- **Planners still make corners,** from the store's short list for that 128-unit square: about what today's reads cost (10 to 35 µs a point; not measured).
- **What bounds it** is the number of bodies and shots and how far each goes in a tick. A budget on cells built would depend on what each PC had cached, and part the two.
- **The price:** a planner can be out by one block about where a body lands. Judge it in the toy; if it shows, let a predictor ask at its contact point only.

**A rewind: only the blow that moved is paid for.** By Netcode's arithmetic, adding each changed square's whole list up again would cost 50 to 80 ms over a heavily cratered one. Build this instead:

1. **Keep the rock, redo only the depth.** A cell's beds, blocks, block middles and healthy heights come from the planet alone (for bedded rock, the `read` rule in Research's `kinds/layered.mjs` takes from the blows only the depth of cut, and whether one is near). Made once, never stale.
2. **A corner keeps the fold's running state** over the older records (bowl sum, deepest groove, heap, rim flags, all before any limit), never the answer: limit then heap isn't heap then limit. The newer records are folded on at each read and the limits applied last, so a rewind never re-adds a square's history.
3. **A cell's answer is reused if the newer records reaching the points it read are the same,** found again from the squares' lists and compared in order by each record's own numbers, **both arrays** (or a re-run that changes only a direction or a tick compares equal). A change elsewhere moves the running hash but not these. Only cells the moved blow reaches, where it was or where it is now, are worked out again.

**"Older" and "newer" go by position in the square's list, never by tick.** A corner or cell vouches for a list up to a position, with the running hash there, and everything after it is folded on or compared. By tick it breaks: a cell made at tick 100, a restore to 70 and a new blow at 75 leaves the older hash unchanged, and "since 80" misses the blow. Where the vouched position sits (20 ticks back, the session's longest rewind) is only a speed choice.

- **Worst case about 20 ms** for a 9-tick rewind: Netcode's 800 cells, all under a blow that moved, at up to 25 µs. A small blow that moved costs a millisecond or two, and a cell it doesn't reach about 2 µs. (Netcode's ceiling of 2,250 cells, which they call not reachable, would be about 56 ms.) At 20 ticks, about twice. Estimates; nothing measured. On top, with or without blocks: the re-run steps and a very big crater's columns. `cutTo(n)` is needed, or the store's index is rebuilt from every record.
- **64-unit cells instead** would quarter the count, about 5 ms worst. They give up the fit: a block's edge up to 32 units from where it's drawn (the limit is 19), and perhaps 16 places in 100 more than a quarter body off, against Research's 4 at 16 units (if it grows with the width; not measured).
- **Cells from the depth grid alone** (no blocks in the match) would cost a rewind almost nothing. They give up the blocks: even with the beds kept, Research measured about 30% of the hole more than a quarter body from what's drawn, usually by a whole bed.

**Time and size.** Research timed the rule in Godot at 9 to 19 µs a call for bedded rock, and 0.35 µs to look up a made cell (`research/planet-ground/BUDGET.md`; rough, on a busy PC). My earlier 10 µs a cell was low. A tier-4 hit is some 2,000 to 5,000 cells at 32 units, 50 to 120 ms if made together, which is why they never are. Memory is a few MB at worst, and dropping old cells is safe: it can't change a value.

- **32 units** (ruled); 16 would be four times the cells and 8 sixteen times. A block's edge can sit 16 units from where the rule has it, inside the quarter body (19) allowed.
- **The meteor gets no blocks** (ruled): a smooth floor.
- **A groove narrower than two cells** is sampled badly by 32-unit corners. World and Research to say how narrow a groove may be.

## 5. What feet and landings need

**The simulation answers, from records and the planet** (bodies from the block cells, planners from the smooth grid, 4a): the height; the slope over ±32 units; the surface (what the bones say at that height, or rubble or paving on top); water; whether it's solid. Every landing, skid, bounce and footing already reads these; nothing reads cracks, and there are no loose resting pieces.

**The picture:**
- **Never writes any of it.** `render/` and `ui/` write no sim state today; the determinism check guards that.
- **May add only what can't be stood on:** in the fighters' band, within about 8 units of the simulation's ground (a proposal; a fighter is 75 tall). **A groove one could stand in, or a slab one would trip on, is a record first.** Outside the band it's free.
- **Loose pieces are never solid,** so in the fighters' band they're under a quarter body (19 units) tall. The tipped slabs of a crater's edge are part of the rule, so they're in the grid and solid.

**Where picture and sim already differ:** the drawn mesh (128-unit nodes) sits up to 50 units low on steep slopes against the 32-unit columns (the body is drawn shifted to match), and a new smooth crater opens over a quarter second while the simulation has it at once (with the block grid, the blocks themselves open together). Grooves and slabs as planned (G1c, G1d) are not solid; a slab that can be stood on comes from the grid instead. The first of these is already past the 8 units: Rendering's to close before feet on broken ground are judged.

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

- **Hash:** the state hash takes the store's count and a running hash of every number (the new array joins it with its switch). The bones data joins the match hash when on. Nothing derived is hashed or sent. **That hash is the one number for the ground** (ruled): no cell is hashed, because which cells a PC has made differs after a rollback. A wrong cell shows as a position mismatch when a body stands on it.
- **Rollback size:** a snapshot copies the whole array today, up to 2 MiB (plus 0.9 with the new numbers). Because records are never edited, **a snapshot needs only the count and the hash**. A restore **shortens both arrays**, not only the count, and should take out just the removed records' reach (`cutTo(n)`), not rebuild from every record. While an intro runs (it swaps two craters) the whole array is kept.
- **Every cache of the ground keys on count and hash,** never count alone: after a rollback the count comes back with other records. Block ground is never remembered above its cell (4a).
- **State outside the records** (the slide queue, a per-box budget) is in the snapshot and the state hash.
- **`data/biomes/craters.json` is in the match hash, whole** (`SimReplay.dataHash`), with its module on or off: its globe block, meteor, tier and struggle numbers are read either way.
- **A joining player** (not built today) takes the list in order and folds the hashes itself; the last must equal the host's. The records are **not enough** to rebuild the ground: some damage is written to the strip only (the slide's berm, heaps and rubble with heap records off), and water, buildings and trees are their own state. Either those become records, or a joiner is sent them too.

## Open

1. **Game Design:** should a face taller than 0.8 bh stop a walking fighter? Today it lifts him up it.
2. **Game Design and Encounter:** planners don't see blocks (4a). Is a predicted landing that can be one block out acceptable?
