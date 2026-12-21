# The thread step: what it needs from other directors (paper plan, World, 2026-12-21)

On paper only, read from main c9c32c7d3 (after the stepped world landed). Nothing was run and nothing changed. It sits on `docs/world/planet-while-you-choose.md` (the plan) and `docs/world/planet-build-audit.md` (the write set), and it answers one question: **which lines of other directors' files does a worker build have to change, and which can World avoid changing?**

## 1. The short answer

Most of the grants the audit feared can be avoided by making the **worker call World's own pure copies** of two small things, instead of changing Simulation's files. What cannot be avoided is small and sits in three places.

| # | File (owner) | What | Grant? | Size |
| :-- | :-- | :-- | :-- | :-- |
| G1 | `sim/core/detmath.gd` `pow` (Simulation) | the 16-slot memo | **No, if World's worker calls `WorldPure.pow`** (the same `exp(y*log(x))` without the memo). Else a 3-line guard. | 0 or 3 lines |
| G2 | `sim/core/box.gd` `_load` slots (Simulation) | `halfX`/`halfZ`/`meets` write static slots | **No, if the build's three callers use `WorldPure` copies.** | 0 lines |
| G3 | `sim/core/constants.gd` and `field.gd` (Simulation): the knob statics `NC`, `PLANET_NC`, `W`, `HALF`, `SimField.R` | Mode 1 or Mode 2 (the EP's open question) | Mode 1: **no file change, but a flag in `SimHost`** (G5). Mode 2: none in Simulation's files; a wide change in World's. | see 3 |
| G4 | `sim/core/sim.gd` (Simulation) | the match's world piece takes a finished record from a worker instead of stepping `pgj` | **Yes** | about 20 lines |
| G5 | `render/core/sim_host.gd` (Rendering) | start and poll a worker (prefetch), a "world busy" flag that holds the demo (Mode 1) | **Yes** | about 30 lines |
| G6 | `net/` (Netcode): `NetWorld.digest` gains the planet part `p`, the "prepare" message, PROTO 12 | Netcode's, as the plan said | **Yes**, Netcode's | theirs |
| none | `sim/core/planet_load.gd` (Simulation) | the worker runs `Job.finishNow()` as it stands; its knob bracket is one thread's | **No** | 0 |

Everything else the build reads from outside `sim/world` is pure (see 2.3).

## 2. File by file

### 2.1 `SimDetMath.pow` (G1)

`pow` keeps a 16-slot memo in `_px`, `_py`, `_pr` (`sim/core/detmath.gd:20-22`, written at `:140-142`), three stores, no lock. The sim's own tick calls it (`pow(0.55, dt)` in `brunt.gd`, `contact.gd`): a worker's write between two of the tick's reads can hand back a wrong `r` for a hit. The memo only ever holds a computed answer, so **the answer without it is bit for bit the same**, and a pure copy changes no digest.

The build calls `pow` in `planet.gd:570`, `climate.gd:447`, `rivers.gd:206`, `settlements.gd:288` (and `crater.gd:326`, `globe.gd:126` only on the match's tick). `sin`, `cos`, `exp`, `log` have no state: their tables (`SIN_C`..`LOG_C`) are filled once at load and only read after. No other static in the file is written.
- **Route A (recommended, no grant):** `WorldPure.pow(x, y)` in World's `sim/world/pure.gd`: the same special cases, then `SimDetMath.exp(y * SimDetMath.log(x))`, and the four build-path calls use it. A World check pins `WorldPure.pow == SimDetMath.pow` on a few thousand random pairs and the special cases, so a change to Simulation's `pow` is caught.
- **Route B (a grant):** guard the memo in `pow`: `if OS.get_thread_caller_id() != _mainId: return exp(y*log(x))` (3 lines and one static).

### 2.2 `SimBox` (G2)

`halfX`, `halfZ`, `meets` and `gap` go through `_load`, which writes about a dozen statics (`_sq`, `_hx`, `_hz`, `_e0x`, ... `box.gd:119-171`). `square` and `halfDiag` are pure. The build's callers: `lanes.gd:62` (`meets`, `square`), `lanes.gd:196` (`halfX`), `landmarks.gd:201` (`halfX`); `settlements.gd` uses `halfDiag` only. `structures.gd`'s uses are the match's, not the build's.
- **Route A (recommended, no grant):** `WorldPure.halfX(b)`, `halfZ(b)` and `meets` computed from `b.fax .. b.w, b.d` with the same sums as `_loadJ`, no statics. A check pins them against `SimBox` on random footprints, square and turned (the existing `box_turn_check` has the generator).
- Route B has no cheap guard: the slots are the function's result channel.

### 2.3 Everything else the build reads outside `sim/world`

By grep of the build's modules (planet, climate, land, sites, rivers, field, size, biomes, lakes, planet_world, plan, waterrec, settlements, lanes, terrain, water, landmarks):
- **Pure or objects:** `SimMathx` (constants; `jclamp`, `f`, `fixed`), `SimRng` (a seeded object, `keyed` is a function of its args), `SimHash.Hasher` (an object), `SimWrap`, `SimState.*` (records made by the build).
- **Knob statics (G3):** `SimConst.NC`, `PLANET_NC`, `COL` (a const), `W`, `HALF`, `SimField.R`. `NC` is read at 142 sites in `sim/world` and 107 outside it.
- **Return slots:** `SimField.ox/oy/oz/sx/sz` (set by `pointAt`/`pointIn`, `field.gd:19-23`), read by `water.gd` (stage B install, main thread) and `landmarks.gd` (it reads `SimField._planet`, a memo lookup, `field.gd:111`).
- **Binding the live match:** `SimField.begin` (22 statics) and `SimField.cur` (`biomes.gd` reads it five times). Both belong to **install, on the main thread**, never to the worker.
- **Match only, not the build:** `SimFx._ev` in `fill.gd`.

### 2.4 The knobs (G3), and what each mode needs

`SimPlanetLoad.Job` brackets `setPlanet` and `WorldDials.use` around every slice and puts the host's values back (`planet_load.gd:97-137`). On a worker the bracket is the same code but the **main thread would read the changed value** between the set and the restore.
- **Mode 1 (the demo stands still while a build runs):** no change to Simulation's constants or field files. The worker may bracket as the job does. What the mode needs is a **"world busy" flag** in `SimHost` that holds the demo's tick and the match pane's reads (G5). This is a look change (a held frame, no dissolve), so it also needs UI's and Orb's word.
- **Mode 2 (explicit context):** the build reads a context object instead of the statics. In World's files: `NC` 142 sites, `PLANET_NC` about 48, `genNow` 8, the climate's 40 derived statics. Simulation's files are not touched, because the worker no longer writes the knobs. It is a wide refactor of World's own code, golden-neutral. About 4 to 6 days.

### 2.5 `sim/core/sim.gd` (G4)

Today the match's world piece steps `pgj` (the stepped world, landed). With a worker, phase 1 starts the worker (stage B's stages 0 to 4: ground, lakes, rivers, first ring, far places, plus the lots, which are what the round-2 profile shows are most of the time) on a private `SimState`, polls it each piece, and on completion runs **install and the rest as today**: stages 5 to 10 (drain, state, `SimField.begin`, warm), still stepped on the main thread. About 20 lines: start, poll, a fallback to the stepped path when `OS.can_use_threads()` is false.

How much a worker takes (cold, big, from the audit's table, before the round-2 split): lakes 2.5 s, `settleFree` 3.9 s, lots 0.3 s, first ring 0.3 s = about 7 of 8.4 s. **The field begin and warm (0.9 s, constant) and the drain (0.5 s) stay on the main thread**, stepped. Warm cache: about 5.3 s at big, of which the worker takes about 3 s. So a threaded stage B removes most of the cold wait and roughly half of the warm floor; the stepped slice (landed) is what makes the rest tolerable.

### 2.6 `render/core/sim_host.gd` (G5), and `ui`

About 30 lines: `prefetch` starts the stage A worker (a `Thread`, low priority; not a pool task) and `prefetch_step` polls it (today it steps the job); the flag for Mode 1; the install at the poll. `ui` and `render` setup pages read the world only through finished records; the audit's section 6 listed the readers, and which of them run on the setup pages themselves is still unread (World reads them first, in step 1).

### 2.7 Netcode (G6)

As the plan said: `WorldPlanet.digest(P, ring)` is World's; `NetWorld.digest` gains `p`, a "prepare" message, PROTO 12. The three rows of the online check are Netcode's with World's digest. Nothing new here.

### 2.8 Registry and lint

A new static in the build's modules without a kind in a registry file fails a **World check in `tools/world-checks.json`**'s run list. That is World's file, so no Tools grant is needed (the plan had assumed one).

## 3. Order, and what each grant unblocks

1. **World alone, no grants:** `WorldPure` (pow, box reads) with their equality checks; the registry and lint; `planet_thread_check` against the main-thread build, with its controls. All green on day one.
2. **Stage A on a worker** (`SimPlanetLoad.Job.finishNow()` on a thread): needs **G5** (Rendering) and the Mode decision; no Simulation file.
3. **Stage B's worker half:** needs **G4** (Simulation). Stages 5 to 10 stay as landed.
4. **Online:** G6 (Netcode), after 1.

Estimates are the plan's, with G1, G2 and G3 (Mode 1) now costing World days instead of other directors' files: about 3 days for step 1, 3 to 4 for step 2, 4 to 6 for step 3.

## 4. What the EP decides

1. **Route A for G1 and G2** (World's pure copies, no Simulation file) or Route B for pow? I recommend A, with the equality checks.
2. **Mode 1 or Mode 2** (the open question, now smaller: Mode 1 costs only the SimHost flag and Orb's word on a held frame).
3. Whether Simulation says yes in principle to **G4** (about 20 lines in `sim.gd`) and Rendering to **G5** (about 30 in `sim_host.gd`), so the parks can be written to the grants when the time comes.

## 5. Not known yet

- Which setup pages read the world while a build runs (audit section 6, unread).
- Whether `landmarks.gd`'s `SimField._planet` read on the worker's path meets the memo of stage A (it should: a lookup; a check row proves it).
- The share the worker takes after the round-2 cuts is estimated from the audit's pre-split table; the first thread probe measures it.
