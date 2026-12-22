# meet-fx: what a sent body does to a building (Low tier), on with the sim's meet

The VFX half of crash-through, built on 8f7bffde2 (nothing it touches, and nothing in sim, has changed up to 74c352658). It draws from the sim's meeting event (`building_hit` with `text` and no `outcome`, sim/core/meet.gd) and writes nothing to the sim. Plan: docs/vfx/ballistic-building-plan.md.

**It ships on and follows the sim.** It draws only from the sim's meeting events, so with data/fight/meet.json off there is nothing for it to draw, and turning the meet on is the only switch (`data/vfx/collapse.json` `meet.enabled` false takes the look out). **It does not need the walls:** nothing in it reads them.

## Apply

`git apply docs/vfx/pending/meet-fx/meet-fx.patch` (no grant needed: every file is VFX's).

| File | What |
|---|---|
| render/vfx/meet_hit.gd (+ .uid) | new: the five outcomes, the big pieces, the spawn rule |
| render/vfx/vfx_hub.gd | tells a meeting from the brunt's `building_hit`, hands it over, keeps the floor path off that building |
| render/vfx/debris.gd | a depth cap on new bits; a count and size multiplier on the burst (old calls unchanged); face, scrape and puff spawners |
| render/vfx/shard_view.gd, vfx_layer.gd | draws the big pieces; draws at all when the game has destruction off |
| render/vfx/ghost_tally.gd | counts no after-images when Rendering draws none (the Low-effects fix you asked to ride this park) |
| render/vfx/collapse.gd, data/vfx/collapse.json, tools/schemas/vfx-collapse.schema.json | the `meet` numbers |
| render/vfx/tools/effects_check.gd | the rows |

## What each outcome draws

| Outcome | Look |
|---|---|
| through | glass, steel and dust in at the face and out the far side; 3 to 8 big floor plates and slabs, 0.8 to 1.5 body heights long, that fly and land, on the heap if the building fell that tick, else at the foot of the far face |
| embed | entry burst only; dust keeps coming from the breach for as long as the body is held |
| bounce | chips and dust thrown back off the face |
| glance | a streak of dust and a few chips along the face |
| stop | a small puff |

- **Read from the event:** `text` (the outcome; an event with an `outcome` field is the brunt's and is left to the old path), `b`, `actor`, `cls`, `amount`, `tier`, `side`, `n`, `k`, `spdOut`, `dur`, `x`, `y`. Nothing is read from `outcome`, `ux`/`uy`, `h` or `victim`; the building's height comes from the building itself.
- **Direction is the body's own way, never a default**: into an end face, the face struck says it; into a front or back face, its velocity (now for a crash through or glance, the tick before for a bounce, stop or embed), and neither way if it had none. Only crash through has an exit burst.
- **A chain draws two rings only**, on the first building (RL-246), with a dust tunnel between towers.
- **Spawn rule:** no piece is made nearer the camera than 60 units behind the deepest fighter.
- **Tier:** at the same ratio a top tier throws more than twice what a base tier does, with slightly bigger pieces.
- **One burst has a ceiling** (`count_max` 1.2 of a whole burst), so that it fits the pool of 460 bits; uncapped, a top-tier burst asked for about 500 and the far side was dropped. Each tower after the first in a run throws less than the one before (0.65 of a first tower's burst, then 0.42, then 0.3: `chain_k`, `chain_floor`), so a six-tower run fits the pool and its last tower still has a burst. An embed, having no far side, throws double at the entry (`embed_k`).
- **Low effects** keeps every big piece and thins the small ones. Reduced motion halves both.
- **One bright burst, then dust and pieces** (`gap_s` 0.17, `gap_reduced_s` 0.33): a burst that follows another inside that time throws no glass, shards, steel or ring, only dust and falling pieces.
- **A body held against a building bursts once** (`let_go_s` 0.25, `slide_dust_s` 0.15): a slide down a face sends a hit nearly every tick (27 glances in half a second in a played Pile-On). Repeats of the same body on the same building give only a puff every 0.15 s until it has been off that building for a quarter of a second. A crash through or an embed after a glance still bursts.
- **A sent body through a tower is never drawn as the old whole-building burst**, with the switch on or off. Before this, a bounce would have drawn as a crash through.

## Checks

Run on 21 December with the walls off and the meet on (a tree with Simulation's meet-without-walls patches, this park and the caught-beam park), with the two burst caps in: the **full effects_check passed every row but two**, both written before the one-burst rule. They now read: the first tower of a run gets the bright burst and each one after still gets its dust or chips; and the direction row draws each meeting with the spacing cleared. The meet rows run again by themselves then: 25 of 25 pass. The full check has not been run once more since that two-row change. The six towers of the run: new bits 141, 21, 9, 4, 43, 24 (the low ones are the quiet followers; every tower still throws its big pieces by class). Held body: 27 glances give 11 bits, then 2 more over 26 ticks.

The data validator passed (372 files, 0 errors).

## Not done

- **Heap radius:** uses `rubbleR` from the fall event when World's field lands; until then 0.75 of the building's width.
- **Landing sound:** the pieces that came down in a tick are listed in `VfxMeet.landed` (x, y, size, tick). Nothing reads it yet; wiring it to Audio needs a cue or a read on their side.
- **Holes** are cut only on a house that stays standing.
- **Pictures:** from the posed scenes' captures (docs/vfx/pending/meet-scenes); see the report.
