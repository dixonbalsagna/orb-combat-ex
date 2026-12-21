# Planet build audit, step 0 of "the planet is made while you choose" (World, 2026-12-21)

Reads, not changes: nothing in the game moved. Main thread only, one Godot at a time at below-normal priority, scratch trees, deleted after. Plan: `docs/world/planet-while-you-choose.md`. Tools: `docs/world/pending/planet-build-audit/` (the census and the probe; `timing-marks.patch` is scratch instrumentation, never applied).

**Read conditions.** This PC with other sessions running (12 Godot processes of theirs, about 37% CPU when I looked), so every time is an upper bound and a repeat varied by up to 25% (medium cold stage A read 4.0 s and 3.2 s). The shares are the reading, not the milliseconds. Setup of every run: planet 7, touch 3, `planetGen` 3 (Orb's state), no horde, cold process, then a warm run in the same run-data folder (the field bake and the places cache on disk are then hot). `huge` is held in `sizes.json`, so it was read with `offered` true in the scratch tree only.

## 1. What the reflection spike found

- **GDScript 4.7 reads and writes a script's statics by name:** `load("res://sim/world/planet.gd").get("_planets")` returns the live static, and `.set(...)` writes it. The script's property list does not list them (1 entry, the file's name), so **the names come from the source** (`static var NAME`, 1,423 of them in `sim/` outside tools and tests).
- So a census can digest every static before and after a build. The tool (`sim/world/tools/statics_census.gd`) feeds each value through MD5 (typed packed arrays by their bytes, dictionaries by sorted key, script objects by their script variables) and diffs two moments. It is read only.
- The same trick is the equality row's "census hash" in the plan's check 1, and the guard for a new static: a build's write set must not grow unseen.

## 2. Time and memory per size (gen 3, ms unless noted)

Stage A = `SimPlanetLoad.Job` run to its end (planet, ring, bake). Stage B = `beginMatch` to its end; **its first piece (phase 0, the head) is the whole world** (`WorldPlanetWorld.gen`), the rest are 2 to 94 ms each except `_mSetupsA` (phase 3, 205 to 235 at every size).

| Size (columns) | Buildings | A cold | A warm | B cold | B warm | B's one long piece (cold / warm) | Static memory after A / after B (cold) |
| :-- | --: | --: | --: | --: | --: | --: | --: |
| small (2,560) | 880 | 1,216 | 61 | 2,481 | 1,973 | 2,222 / 1,725 | +2 / +18 MB |
| medium (4,800) | 3,055 | 3,217 | 140 | 3,015 | 1,970 | 2,766 / 1,695 | +5 / +40 MB |
| big (9,600) | 6,954 | 10,385 | 404 | 8,651 | 5,260 | 8,357 / 4,981 | +18 / +83 MB |
| huge (19,200) | 13,821 | 15,809 | 510 | 14,371 | 7,152 | 14,055 / 6,802 | +69 / +122 MB |

- **The cold planet is the wait; a planet seen before is not.** Stage A drops to under half a second at every size once the bake and the places are on disk (WorldFieldCache; keyed by data, not code). The prefetch the game already has covers stage A; its value is for a planet the player has not made before.
- **Stage B has a floor that does not shrink with the cache:** warm B is 2.0 s at medium, 5.3 s at big, 7.2 s at huge. It is the part nothing prefetches today, and it is one frame (the long frame Rendering measured, `docs/rendering/big-planet-load-stall-2026-12-21.md`: their shares agree with the table below).
- **Memory:** the whole build's static memory is +100 MB at big and +190 MB at huge over a bare process (cold, stage A plus stage B). A second planet record beside a live match at huge is therefore about 190 MB. Memory was never the limit; time is.

## 3. Where stage B's time goes (the world piece, ms; cold / warm)

| Part | medium | big | huge | What it is |
| :-- | --: | --: | --: | :-- |
| lake records (`lakeOf` per lake, then `riversNear`) | 30 / 36 | 2,494 / 2,436 | 4,245 / 3,977 | the ring's valleys flooded in two dimensions: **14 lakes at big, so about 170 ms each**; `riversNear` is about nothing |
| `settleFree`: every place the first ring does not hold | 1,320 / 170 | 3,859 / 391 | 7,675 / 827 | the places cache (`PLACES_REV`) makes warm cheap: 35 ms a place cold at big (112 places) |
| `SimField.begin` + `warmNear` round the touch-down | 915 / 944 | 909 / 1,048 | 897 / 841 | **constant, about 0.9 to 1.0 s at every size**: it follows the warm radius, not the planet |
| pads and the drain under buildings (`lotRecords`, `drainUnder`) | 61 / 71 | 515 / 557 | 631 / 589 | grows with the buildings |
| the first ring's settlement (`settle`) | 195 / 209 | 273 / 233 | 219 / 204 | one town and one city on the ring |
| free-lot records | 214 / 232 | 226 / 242 | 213 / 222 | |
| everything else (trees, lakes plan, rivers cut, lanes, index, water init) | about 25 | about 50 | about 100 | `WorldWater.init` reads about 40 ms in my split |

- **Not split yet:** `SimField.begin` from `warmNear`. Rendering reads `WorldWater.init` at 11% (1,166 ms on their busy PC) where my split has water init at about 40 ms and the warm at 0.9 s. They are most likely the same second under another label; the slice's first probe should put a mark on each.
- **What a steppable slice has to cut:** the lake loop (a lake is about 170 ms at big, so a piece needs steps inside `lakeOf`'s flood frontier, not a lake a piece), `settleFree` a place a piece (35 ms cold at big, 3.5 ms warm: cold needs rows or districts as steps), the pads and the drain a batch of buildings a piece, `warmNear` a node batch a piece. The loading step budget is `RenderLook.LOAD_STEP_MS` 14 ms.

## 4. What a build writes (the census)

A cold process, medium, gen 3, each diff taken after the stage:
- **Stage A wrote 118 statics.** About 80 are data a first caller loads (`_d`, `_hash`, `_loaded` and the knobs derived from them: `WorldClimate` 38, `WorldLand` 27, `WorldSites` 13, `WorldRivers` 7, `WorldSize` 5, `WorldDials` 3); about 30 are the real state: the planet and slice memos (`WorldPlanet._planets`, `_slices`, the noise memo `_vcKey/_vcSlot/_vcVal`), `WorldField._fields` and its bindings, `WorldLand`'s last-point scratch (`_zP`, `_zx`, `_zy`, `_zz`, `_zR2`, `_cand`, `_dk`), `WorldClimate._cT/_cM` (a return slot), `SimDetMath._px/_py/_pr` and `SimField.R`, the field cache counters.
- **Stage B, cold, wrote 325 more.** 59 are the data-load statics of modules the build calls for the first time (`_d`, `_hash`, `_loaded`); the rest are the same modules' derived knobs (`SimShots`, `SimIntro`, `SimMood`, `SimPause`, `SimDepth`, `SimPower`, `SimBrake`, `WorldContact`, `WorldGround` ...). A process that already ran a match (the game's real state, with its demo) has loaded nearly all of them; this is the upper bound a priming step has to cover.
- **A warm build of another seed wrote 75.** This is the set that actually races. By module:

| Module | Statics | What they are |
| :-- | --: | :-- |
| `core/field.gd` (`SimField`) | 22 | the sim's ground read **for the current match**: `SimField.begin` rebinds it (ring, records, serial, change list, node caches) |
| `world/land.gd` | 8 | the last-point cache of the land read (`_zP`, `_zx`, `_zy`, `_zz`, `_zR2`, `_cand`, `_dk`, `_rB`) |
| `core/box.gd` (`SimBox`) | 7 | **scratch return slots**: `_n0x .. _n1z`, `_kk` carry a function's result through statics |
| `world/contact.gd` | 7 | derived surface tables filled on first use (`_gAbs`, `_gFur`, `_gGrip`, `_gRough`, `_colSurf`...) |
| `world/field.gd` | 7 | the planet field memo `_fields` and its bindings (`_la`, `_lb`, `_lf`, `_vb`, `_vf`, `_vh`) |
| `world/planet.gd` | 5 | `_planets`, `_slices`, the noise memo `_vcSlot/_vcKey/_vcVal` |
| `world/biomes.gd` | 4 | **the match's own binding**: `planetCols`, `fineCols`, `worldId`, `_ids` |
| `world/waterrec.gd` | 3 | `_ix`, `_twinMemo`, `digLog` |
| `core/detmath.gd` (`SimDetMath`) | 2 | **`pow`'s 16-slot memo** (`_px`, `_py`, `_pr`; two of the three changed in this read) |
| `director/beam_space.gd`, `world/climate.gd`, `world/field_cache.gd`, `world/plan.gd` | 2 each | derived knobs, `_cT/_cM` return slots, counters, `_memo` and `lastGround` |
| `core/dir.gd`, `world/collateral.gd` | 1 each | lazy tables |

## 5. What this changes in the plan

1. **A worker that touches `SimDetMath.pow` or `SimBox` races the live match's tick, not only itself.** `pow` memoises its last answers in a 16-slot direct-mapped table written as three separate stores (`x`, `y`, `r`): a thread reading between the stores of another can take a hit with the old `r`, and the sim's own `pow(0.55, dt)` calls are exactly this. The same shape holds for `SimBox`'s scratch slots. Both are **Simulation's files**: a worker is only safe if they become safe for any caller (for example, the memo and the slots used only on the main thread, tested by `OS.get_thread_caller_id()`, or passed in). It is a grant for the thread step, not for the stepped slice. It also means a worker cannot be added piece by piece without checking each call it makes against this list.
2. **Stage B binds the live sim.** `SimField.begin` (22 statics) and the biome binding are not part of a pure function: they are what makes the match's ground *current*. In a threaded stage B they must move out of the build and into the install step: the worker builds the records and the nodes, the install binds. `warmNear` (the constant 0.9 s) fills `WorldField.of(P)`'s node pool, which belongs to the planet, so it can stay on the worker. This is a refinement of section 3.3 of the plan, and it is why stage B stays on the main thread first, as the EP decided.
3. **Stage A's real write set is about 30 statics**, and it is mostly mine (the memos and the last-point scratch). The three estimated days for isolation stand, plus the `SimDetMath` and `SimBox` grants.
4. **A planet seen before is nearly free in stage A**, so the prefetch's win is the new planet. The wait that remains for a returning player is stage B's floor (2.0 s medium, 5.3 s big warm): the stepped slice is what Orb feels, not the thread.
5. **The first slice, stage B in steps on the main thread**, has these pieces by cost at big, cold: settleFree (3.9 s, 112 places), the lake loop (2.5 s, 14 lakes at 170 ms), the field warm (0.9 s), pads and drain (0.5 s), the first ring (0.3 s). Every piece must be cut below the 14 ms step, so lakes and cold places need steps inside, which is the slice's real work. Cost with steps unchanged: the same total, spread over frames (a moving bar for about 9 s cold at big). The stepped == whole proof is the golden plus `NetWorld.digest` at tick 0.

## 6. Who reads the world while a build would run (the main-thread readers in setup pages)

`ui/core/ui_sim_bridge.gd` (the campaign globe's places), `ui/widgets/ui_globe_land.gd`, `render/core/far_land.gd`, `ground_field.gd`, `tile_field.gd`, `render/camera/split_rig.gd`, `render/vfx/biome.gd`, `render/core/main.gd`, `render/core/sim_host.gd`. The demo match behind the menu is the biggest reader (it ticks the sim and draws the ring); that is the Mode 1 question for Orb. Not yet read: which of these run on the setup pages themselves rather than on the campaign screens.

## 7. Not done, and next

- The `SimField.begin` and `warmNear` split, and the size of the lake loop's worst lake (the slice's first probe).
- A census of a process that has run a match (the game's boot), to shrink the 325 to what a priming list really has to load.
- The registry file and the lint (a new static in the build's modules without a kind fails the data job): written with the checks in step 1, from this write set.
