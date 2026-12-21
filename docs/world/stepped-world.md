# The match's world in steps (World, 2026-12-21; the first slice of "the planet is made while you choose")

Park: `docs/world/pending/stepped-world/`. Plan: `docs/world/planet-while-you-choose.md`; times before: `docs/world/planet-build-audit.md`; Rendering's read of the long frame: `docs/rendering/big-planet-load-stall-2026-12-21.md`.

## What it does

`WorldPlanetWorld.gen` built the whole match world (the ground, the lakes' records, the first ring's places, every other place, the lots, the drain, the lanes, the field's begin and its warm, the water) inside `SimCore._mHead`, one piece: 8.4 s cold and 5.0 s warm at Big on this PC (14.1 and 6.8 at Huge). It is now a job, `WorldPlanetWorld.GenJob`, and `gen` is that job run to its end. A step is one unit of the world's own work, the same on any machine; the host runs steps until its frame's load time (`RenderLook.LOAD_STEP_MS`, 14 ms) is spent, as the planet load does.

| Stage | A step is | Unit cost (Big) |
| :-- | :-- | :-- |
| ground (trees, lakes planned, rivers cut) | the whole stage | about 15 to 40 ms |
| lake records | one lake (`lakeOf`) | **170 ms, the worst 740 ms** |
| rivers near | the stage | about 0 |
| the first ring's places | one chord (`SettleJob`), then the beyond-the-lanes claims | 20 to 250 ms |
| every other place | one place laid, then one place assembled (`FreeJob`; 2 x P.n steps) | 3.5 ms warm, 35 ms cold, worst 100 ms |
| the first ring's lots | with the far places' end | **about 245 ms** |
| the buildings put in the state | the stage | small |
| the drain under buildings | 32 buildings (`WorldWaterRec.drainStep`) | 2 to 20 ms |
| lanes, index, arrays | the stage | 20 ms |
| field begin | the stage | small |
| the warm round the touch-down | 256 cells of the disc (`WorldField.warmNear`'s own budget and state) | about 11 ms |
| water, collateral, epoch | the stage | small |

Nothing in it draws a clock. The host decides how many steps a frame takes.

## Same world, stepped or whole

- **Against main before the change** (an unchanged clone), six setups (planet 7 small, medium; planet 12 medium; gen 2; gen 1; planet 5 Big): the world's digest at tick 0 (`NetWorld.digest`: ground, towns, state hash, building count), the field records and the planet direction array, and the state hash at tick 60 are **identical**, in plain data and in Orb's state (`orb-state.mjs`).
- **The golden** (`parity.gd`): passes (matches and replays, a planet match of 3,600 ticks: identical). `load_split.gd`: passes.
- **`world_step_check`** (new, `sim/world/tools/`, in `tools/world-checks.json`, 33 s): five setups started whole and in steps, with another match ticked every fifth step (which changes the statics a world reads); digest at tick 0 and the state at tick 60 equal; the world came in 153 / 244 / 247 steps (gen 3), 14 (gen 2, gen 1). The control (`--negative-control`, a different touch-down for the stepped start): every row differs. 0 failed in plain data and in Orb's state.
- 25 World checks that call the changed functions (everywhere, size, lanes_laid, field_plan, city_landmarks, places_cache, town_cache_key, landmarks_cache, sea_buildings, flat_buildings, epoch, lake_pool, lake_dig, far_streets, campaign, box_turn_world, landmarks, hover_start, demostart, density, pack_land, roof_send, heap_records, planet_cache, lake_places): 0 failed in plain data; epoch, pack_land, places_cache, town_cache_key, everywhere and lake_pool: 0 failed in Orb's state. `world-checks.mjs --verify`: ok, 131.

## What a frame sees now (stage B, this PC with other sessions running; times in ms)

| Size | One block before | Pieces now | Longest world piece | World pieces over 50 ms | Total (cold / warm) |
| :-- | --: | --: | --: | --: | --: |
| small | 2,222 | 153 | 188 | 9 (cold) | 2,548 / 2,111 |
| medium | 2,766 | 244 | 250 | 10 | 3,261 / 2,041 |
| big | 8,357 cold, 4,981 warm | 404 | 742 (a lake) | 37 cold, 16 warm | 8,787 / 5,293 |
| huge | 14,055 / 6,802 | 693 | 569 | 72 / 29 | 16,276 / 8,210 |

- The one long frame becomes a bar that moves: at Big cold 404 pieces, most under 14 ms, so about 600 frames of the loading screen. **The total time is the same** (stepping adds nothing outside the run-to-run noise of this busy PC: Big 8.65 to 8.79 s cold, Huge 14.4 to 16.3 s where its planet load varied the same way); what changes is that no frame is longer than 0.75 s at Big (was 8.4 s) and most are under 50 ms.
- `SimCore._mSetupsA` (Simulation's, 205 to 285 ms) is now the longest piece after the world's, as Rendering's note said.

## What is left, in order of the worst frames

1. **A lake is one piece (170 ms, worst 740 ms at Big, 14 lakes).** `WorldWaterRec.lakeOf`'s flood is a priority flood over a sorted list (`heap.insert(lo, ...)`, O(n) an insert, so O(n^2) a lake): two ways, a resumable flood (steps inside the loop), or a real heap keyed by (pass, insertion order), which keeps the order and is a speed-up. Not measured yet: the flood's share of a lake, and how many nodes the big ones hold.
2. **The first ring's lots, about 245 ms at every size** (`WorldField.lotRecords`: groups, then `_blends` over every pair of lots): steps by group, and `_blends` as its own steps.
3. **A first-ring chord up to 250 ms** (`WorldPlan.lay` for a city): inside `lay` there is no seam yet.
4. **A cold far place 35 to 100 ms** (`WorldPlan.layFree`): rows or districts as steps.
5. The drain is 2 to 20 ms a chunk (the chunk could follow the lakes near, but no frame is long).

## The grants (the park's second patch, `stepped-world-grant.patch`)

- **Simulation's `sim/core/sim.gd`** (about 25 lines): `MatchJob` gains `pgj`, `hadPlanetWorld`, `worldSteps`; phase 1 steps `pgj` when it is set; `progress()` reads `pgj.progress()` (90% of the bar) then the pieces after; `_mHead` calls `WorldPlanetWorld.begin(S, setup)` instead of `gen` and falls to `WorldTerrain.genBegin` when it returns null (the slice was not read), as `gen` returning false did. No hashed state, no data.
- **Rendering's `render/core/sim_host.gd`** (one block): `load_step` runs a match's pieces until `RenderLook.LOAD_STEP_MS` is spent (it ran one a frame), as the planet's load already does.
- **`sim/core/planet_load.gd` is not needed for this slice.** The planet's own load (stage A) is untouched. The earlier note that it needed a phase was for doing stage B inside the load; the match's own pieces do it better.
- The `SimField.cur` binding: each step re-binds the statics a world reads (the generation, the dials, the biome columns, `SimField.cur` once the field has begun), because another match ticking between two steps changes them; `MatchJob.step` binds only five.

## Apply (after Simulation's walls and projectiles parks; both patches checked on main 9c97bf4eb)

    git -c core.autocrlf=false apply docs/world/pending/stepped-world/stepped-world.patch
    git -c core.autocrlf=false apply docs/world/pending/stepped-world/stepped-world-grant.patch

`stepped-world.patch`: `sim/world/planet_world.gd` (`GenJob`, `SettleJob`, `FreeJob`; `settle`, `settleFree` and `gen` are the jobs run to their end, so the calm turn's `settle` and every tool's call are the same code), `sim/world/waterrec.gd` (`drainOn`, `drainStep`; `drainUnder` calls them), the new check and its `.uid`, the probe's list of the longest pieces, `tools/world-checks.json`. The golden does not move. Re-run `world_step_check` and the parity golden after the walls and projectiles parks land.
