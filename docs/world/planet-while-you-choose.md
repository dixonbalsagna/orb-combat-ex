# The planet is made while you choose your fighter (paper plan, World, 2026-12-21)

For the EP, on ADR 0016 item 4 (native threads allowed, the sim stays deterministic). **Paper only: nothing built, nothing run for this plan.** Where a figure is a measurement it names its source; every "would" and every estimate in days is mine, from reading code, not from a spike. It is planned as one piece with my owed stepped match start (the two are the same cut: work done before the match, read back at the match's start).

Read first: Performance's `docs/perf/native-wins-plan-2026-12-21.md` (item 1, and its rule for every thread), the stand-in's `docs/ep/proposals/going-native-what-orb-would-want.md` (item 3, rule 5 and the "Threads hand over whole results" rule), ADR 0016.

## 1. What exists today (read from main 9d7431f2a)

- **A prefetch exists, on the main thread.** `SimHost.prefetch(setup)` (render/core/sim_host.gd) is called by `Main._on_menu_changed` whenever the menu's choices change. It starts a `SimPlanetLoad.Job` and spends `SimRun.planetUnitsPerRead` units (about 5 ms) a frame on it (`prefetch_step`) while the player chooses; `new_match` takes up what is left of it. The same choice does not start it twice (`planet_key`: planet, generation, touch-down, arena, size in columns, dials). A changed choice starts over.
- **What the prefetch covers (stage A, "the planet").** `SimPlanetLoad.Job`: gen 2's plates, the climate grid, the flow field (rivers), the places, gen 3's field bake, and the match's ring read (`RingJob` or `SliceJob`). It ends with the planet memoised in `WorldPlanet._planets` and the ring in `_slices`/`_fields`. `make(seed)` is this job run to its end, so stepped equals whole already.
- **What it does not cover (stage B, "the match's world").** `SimCore.beginMatch` phase 1 runs World's world piece for a planet match (`WorldPlanetWorld.gen`, planet_world.gd:282): the ring's ground (`S.base`), the first ring's settlements, **the far towns** (`settleFree`), the lakes and rivers cut into the ring, **the lake records** (`WorldWaterRec.lakeOf`), the pads, **the drain** under buildings, the lanes, the index, the warm of the nodes round the touch-down. On my big-planet read (2026-12-20, this PC) that is an 11 s block at match start: far towns 4.8 s, lake records 3.2, warm 1.3, drain 0.7. This is my owed item. On the older read (`docs/world/planet-sizes.md`, cold, planet 7 touch 1, one AI match, start plus 600 ticks): tiny 1.9 s, small 0.9, medium 0.5 (cache warm), big 3.4, huge 7.9. The two reads are different dates and codes; step 0 below re-reads every size on today's main.
- **Stage B is fighter-free.** It draws from its own streams (layout seed 4242, per-settlement keys), never `S.rng`. The only world code that reads fighters is `openingHover`, after the world is built. So the planet and the match's world are a pure function of the planet part of the setup (planet seed, generation, size, dials, touch, arena) and the data, and the fighter page cannot change them.
- **Netcode today.** No planet crosses the wire: each PC builds from the seed and setup (`docs/net/planet-sizes-net.md`). A joiner builds its own match from the host's offer (`NetHandshake.adopt`, `NetOffer`) only when the host offers it, reports "building" every second, and says hello when built. The hello carries `NetWorld.digest` of the match as built at tick 0 (ground `g`, tick-0 state `s`, building count `n`); two worlds that differ refuse each other (PROTO 9, `failReason` "world"). The first PC to finish waits ("Waiting for the other PC"); a joiner's frame can last seconds today, which the 8 s drop rule has to be kept clear of.
- **The pattern for a thread is in the game already.** `net/session.gd:629` hashes a *copied* snapshot on `WorkerThreadPool` and joins it later. That job reads a copy and writes one slot nobody else touches. A planet build cannot be that simple, for the reason in section 3.

## 2. What the plan builds, in one picture

```
menu choice changes -> planet_key
   -> BuildJob(key) on ONE low-priority worker (latest choice wins; a stale result is dropped, never installed)
        stage A: planet + ring          (SimPlanetLoad.Job run to its end, same code)
        stage B: the match's world      (WorldPlanetWorld.gen on a private scratch SimState, same code)
        hands back ONE record by value: Planet P, ring slice, the world's fields, the memo entries it filled
   -> main thread, a frame the host polls: INSTALL (memo inserts, S fields = the record's arrays, statics bound)
   -> Start: beginMatch phase 1 finds the record for its key and installs it; else it runs as today (stepped)
```

- **The worker runs the same code, not a second implementation.** The threaded result is the stepped result by construction wherever no shared static interferes; the checks in section 4 are there to prove that, not to hope for it.
- **Install is a step the sim waits at** (ADR 0016 item 4, Performance's rule): never "when the worker finishes". `beginMatch`'s world piece is the install point: if the record's key matches it installs (a few ms: assigning arrays, memo inserts, `buildIndex`, `WorldWater.init`, `WorldCollateral.init`), else it builds as it does now. Finish time, core count and machine speed then change *when* the record is ready, never *what* is in it.
- **The fall-backs are the current paths, unchanged.** Threads unavailable (`OS.can_use_threads()` false: the internal web build, a one-core machine) or a stale record: the stepped prefetch and the stepped world piece as they are. They stay as the oracle for the checks.
- **Stage A before stage B.** Stage A is the smaller, simpler cut and gives the first real win (`WorldPlanet.make`: 1.1 s native, 1.7 s on gen 2, Performance's figures; bigger sizes more). Stage B is the larger win (the 11 s) and the harder cut (section 3.3). They are separate phases below, and stage B can ship alone as slices on the main thread first (that is the owed stepped start), with the worker a second step.

## 3. The shared statics (the EP's question), found by reading

**Count.** `sim/world` holds 622 `static var` lines in 41 files (largest: contact 76, land 60, climate 42, landmarks 34, fill 32, rivers 25, campaign 25, craters 22, sites 21). Most are not on the build's path. The path's are in three kinds, and only the last two race.

| Kind | Examples (file) | Race? | What the plan does |
| :-- | :-- | :-- | :-- |
| **Data**: a module's JSON read once (`_d`, `_loaded`, `_hash`, `_errors`) and the knobs derived from it (`K_*`) | `WorldLand`, `WorldRivers`, `WorldLakes`, `WorldFill`, `WorldSites`, `WorldGround`, `WorldDials`, `WorldPlanetSize`, `WorldField` | **Yes, once**: the first caller loads it. Two first callers, or a worker reading while main loads, is a half-filled read. | **Prime** every data module on the main thread before a worker starts (a `WorldBuildPrime.prime(setup)` that calls each module's loader and touches each class), and count loads that happen off the main thread: the check requires 0. |
| **Knobs bound per call** (a module's mode, set around a piece and put back) | `WorldClimate.useGen` (rewrites about 40 `_k*` statics and `_kTab`/`_kTE`/`_kME`), `SimConst.setPlanet`/`setArena` (`NC`, `PLANET_NC`), `WorldDials.use` (`_on`), `WorldBiomes.planetCols`/`fineCols`, `WorldPlanet._octOff` (set and reset inside `farField`) | **Yes, hard.** `SimPlanetLoad.Job._init` and `step` bracket exactly these round every slice. The demo match behind the menu, the renderer and the UI read the same statics (reads outside sim/world: `SimConst.NC` 107, `PLANET_NC` 20, `curGen` 9, `planetCols` 10, `fineCols` 10; inside: `NC` 142, `PLANET_NC` 48). A worker that sets them changes what the main thread reads between two lines. | The decision in section 3.2. |
| **Memos filled by calls** (a cache keyed by input) | `WorldPlanet._vcSlot`/`_vcKey`/`_vcVal` (the noise lattice memo: a slot a seed, cleared at 4,096 slots, planet.gd:153), `WorldPlanet._planets` and `_slices`, `WorldField._fields`, `WorldPlan._memo`, `WorldWaterRec._twinMemo` and `_ix`, `WorldSize._rc*` (the relief cap memo keyed by `NC`), `WorldClimate._alias` | **Yes, hard.** The noise memo is the sharpest case: a direct-mapped cache whose key and corners are written in separate statements (`_vcFill`), shared by the planet's noise reads. Another thread's read between the two returns a wrong corner: a different planet, silently, without a crash. | Per-job memo objects the worker owns, handed back; installs into the shared memos only on the main thread (3.1). |
| **Test overrides** (`*Override`, `*Off`) | `WorldPlan.everywhereOverride`, `WorldWaterRec.digOverride`, `WorldField.refineOverride`... | Only if a check sets them while a worker runs. | The census check pins them to their defaults for any threaded row. |

### 3.1 Memos: the rule

A worker never writes a static that the main thread can read. So:
- the noise memo becomes an object (`WorldPlanet.NoiseMemo`) owned by the job and passed down `_fbm`/`_vn` (a parameter, so the arithmetic is the same; the memo is kept, not removed: the planet read walks a ring column by column, most columns in the cell of the one before, and the memo is what makes that cheap);
- `_octOff` becomes a parameter of `farField`'s coarse read, not a static set and reset;
- `WorldPlanet._planets`, `_slices`, `WorldField._fields`, `WorldPlan._memo` and `_twinMemo`: the worker fills **private** dictionaries in its record, and the install step merges them into the shared ones on the main thread. Order of merge is by key, so it is the same however the worker ran;
- `WorldFieldCache.store` (the disk write of the bake) happens after the result is handed back, as a task of its own, to a unique temp name renamed on completion. Reads of the cache are pure and can stay on the worker.

### 3.2 The knobs, and the decision this plan needs from the EP

There are two honest ways to stop a worker clobbering `NC`, `curGen`, the dials and `planetCols`:

| | Mode 1: quiet main | Mode 2: explicit context |
| :-- | :-- | :-- |
| What | While a build runs, the main thread runs no World code: the demo match is not ticked, the match pane does not read the world, the UI reads only finished records. The worker owns the knob statics, as the stepped job does now between slices. | The build gets a context object (generation, columns, arena columns, dials, the derived climate knobs) and reads it instead of the statics. The worker writes no shared static at all. |
| Cost to build | Small: a "world busy" flag, and one place (`SimHost`) that holds the demo while it is set. | Large: stage A reads the knobs in about 48 `PLANET_NC` sites, 8 `genNow` sites and the climate's 40 derived statics; stage B reads `SimConst.NC` at 142 sites in `sim/world`. A real refactor of `sim/world`, golden-neutral but wide. |
| Cost to the player | The demo behind the menu stands still, and the match pane shows its last frame, while a build runs. That is a look change (no dissolves, no fades: so a cut or a plain still, and it needs UI's and Orb's word). The setup pages themselves stay live. | None: the demo runs, a planet preview can read the finished record. |
| Risk | A main-thread read slipping in (a render call, a UI globe, a keypress path) is a silent race. Guarded by the flag, an assertion in each World entry point under test, and the check's main-thread hammer row. | A missed read is the same silent race; the census (below) is the guard. |

**Recommendation: Mode 1 for the first cut (stage A on a worker), with Mode 2 done only for what the audit says is cheap, and Mode 2 for stage B before it goes on a worker.** Reason: stage A needs only the planet half's knobs, and mode 1 makes it safe without touching 600 statics; stage B's scratch state and `NC` coupling are what actually need the explicit context. If the EP will not pause the demo, stage A waits for Mode 2 and the date moves out with it. This is the one question for Orb (a frozen picture behind the menu while a big planet builds), asked as a picture, not as a list.

A third route, a separate Godot process that builds and writes a planet file, isolates statics completely and uses every core, but it needs a serializer for the whole planet and match world, pays the script-load floor (2.5 s) per start, and is not what ADR 0016 asked for. Named so it is a rejected option and not a forgotten one. A fourth, loading a second copy of every script to get a second set of statics (`CACHE_MODE_IGNORE`), does not work: `class_name` references resolve to the one registered class, so the copies would still call the originals.

### 3.3 Why stage B is harder than stage A

`WorldPlanetWorld.gen(S, setup)` writes into the sim's state as it goes (`S.base`, `S.buildings`, `S.trees`, `S.fieldRecs`, `S.bDir`, `S.lanes`, `S.world`, `S.frame` via `SimField.begin`), and reads `SimConst.NC` for the arena's columns throughout. A worker would run it on a private `SimState` made by the same head piece (`_mHead`), and the install would move the record's arrays into the real `S`. The pieces that read the live world while the worker runs are the demo and the render (Mode 1 holds them still). `SimState.sealFresh()` (the generation records sealed piece by piece, snapshots share them) is the existing precedent for "a built record handed over whole".

### 3.4 How the audit is done (step 0, before any thread)

- **Census.** A tool (`tools/world-statics`, node or a GDScript check) that lists every `static var` in the build's modules with its kind, kept as a registry file; a new static in those files without an entry fails the data job. If Godot 4.7's GDScript reflection can read static variables (a half-day spike: `script.get(...)` on a static), the same tool hashes every registered static's value before and after a build. That gives two things: the **write set** of a build (what it changed), and the equality hash used by check 1. If reflection cannot, the write set is found by the assignment grep per file and the check compares the planet and world digests only.
- **Loads off the main thread.** Each module's loader counts a call made when `OS.get_thread_caller_id()` is not the main thread's; the check requires 0 after priming.
- **Main-thread readers during the setup pages.** Known today: `ui/core/ui_sim_bridge.gd` (places for the campaign globe), `ui/widgets/ui_globe_land.gd`, `render/core/far_land.gd`, `ground_field.gd`, `tile_field.gd`, `split_rig.gd`, `render/vfx/biome.gd`, `main.gd`, `sim_host.gd`. The audit lists which of them run while a build would (Mode 1) and what each reads.

## 4. The two checks that land before anything moves

Both are written against today's main-thread build first, so they are green on day one, and they prove they can fail.

**Check 1: `planet_thread_check` (World, CI data job, a new line in `tools/world-checks.json`).** For each of seeds 7 (the default), 3 and 12, gens 2 and 3, sizes small and medium (big and huge nightly, because of the time):
1. Build on the main thread through the stepped path (`SimPlanetLoad.Job` in slices of 5 ms, as the game does) and take `planetDigest` (a new `WorldPlanet.digest(P, ring)`: MD5 over the plates, the climate grid, the flow field, the places, the field bake's node hash and `sliceHash` of the ring) **and the world's digest** (`NetWorld.digest` of the match built from it).
2. Build the same on **one worker**, then on **N workers at once** (the same seed on all N, plus other seeds), N from 2 to 8 (the check starts its own `Thread`s, so N is not at the mercy of the engine's pool size), and compare every digest to step 1.
3. **The interference row:** while a worker builds, the main thread hammers the shared modules the way the game would (noise reads of another seed, a gen 1 demo ticking, `WorldPlanet.make` of another seed). The result must be equal.
4. After the builds, the census hash of the registered statics equals the main-thread run's (mode 1: the worker's writes are the stepped job's own).
5. Loads off the main thread: 0.
6. **Controls (the row must fail):** (a) a test hook that makes the job write one registered static it should not: the census row fails; (b) a hook that flips one noise memo write order/skips the lock the 3.1 object removes: the planet digest differs (deterministic: the hook skips the memo's key write, so a hit returns the previous cell). A race control that depends on timing is not used, because a flaky control is not a control.
7. A machine with one core, or with threads off, takes the stepped fallback; that path is compared too. The check does not assume more cores than the runner has: N workers on fewer cores still interleave, which is what a race needs.

**Check 2: the online row (Netcode's with World's digest).** Two parts:
- **A planet part in the hello** (`NetWorld.digest` gains `p`: `WorldPlanet.digest` of the planet and ring, before the world is built). It is also sent as its own small message when stage A finishes, so a thread fault refuses at the planet, before stage B's seconds are spent, and the card names "the planet" instead of "the towns". PROTO 12 (the hello grows by about 20 bytes).
- **`lan_check` rows:** (i) host built on a worker, joiner built on a worker: equal, the match starts; (ii) host built **stepped on the main thread** and joiner on a worker (a threadless machine against a threaded one: the real mixed case): equal, starts; (iii) control: the joiner's build perturbed by the same hook as check 1: refused, `failReason` "world", `worldDiff` naming the planet part, before tick 0; (iv) the joiner's `building` heartbeat keeps coming once a second through a long build (the main thread is no longer blocked by it), so the 8 s drop rule is not near.

Neither check changes a golden: the digests are read-only, the sim's state is unchanged.

## 5. What changes for LAN and online

- **The joiner builds the host's planet from the host's choices, as now,** and today it starts only when the host offers the match, with the host waiting. With the plan the host announces the **planet part** of its setup (the same fields that make `planet_key`) as soon as the peers are connected and again whenever it changes ("prepare": planet, gen, size, dials, touch, arena; no fighter, no seed of the match). The joiner's `adopt` is unchanged and is the final word; the prepare message only lets the joiner prefetch in the background while the pair choose fighters. A prepare that the final offer contradicts is dropped, never installed. This is a new message and a PROTO bump in Netcode's hands (the same bump as the digest part).
- **Both PCs build at the same time,** so the start waits for the slower PC's build to finish, not the sum of both. Determinism does not depend on which is first: the digests are compared before tick 0, as today, now on the planet and then on the world.
- **The match key is unchanged.** Seed, AI flags and setup as sorted JSON plus the data hash; the setup's planet keys are in it already.
- **A threadless or slow PC** (no thread, one core, an old laptop) builds stepped on its main thread, as now, and starts when done. The other PC waits ("Waiting for the other PC") as today; the `building` heartbeat shows how far.
- **Online by short code (WebRTC, native):** the same, over the data channel once connected. The browser online path is retired by ADR 0016 and not planned.
- **Memory:** a second planet record lives beside the current match's while a build runs. At huge the per-column state is 672 KB and the planet record more; the number per size is a step 0 measurement (`Performance.monitor` on a native run), not assumed.
- **Rollback and snapshots:** untouched. The record is installed before tick 0, and a snapshot's world fields are copied from `S` as before.

## 6. Order, owners, estimates

| # | Piece | Owner | Estimate (mine) | Needs |
| :-- | :-- | :-- | :-- | :-- |
| 0 | **Audit and measurements** (main thread only, no behaviour change): the census tool and registry, the reflection spike, per-size stage A and B times on today's main (small to huge, gens 2 and 3), the write set of a build, the main-thread readers in setup pages, memory per size | World (Performance reads the times) | 1.5 days | nothing |
| 1 | **The two checks, green and with controls**, against the main-thread build; `WorldPlanet.digest`; the planet part of the hello | World; Netcode for the hello part | 2 days World, 1 day Netcode | EP's yes to the digest part (Netcode's files) |
| 2 | **Isolation of stage A**: noise memo object, `_octOff` parameter, priming, private memos with an install step, the cache write as its own task | World | 4 to 7 days (by the census: the write set decides) | step 0 |
| 3 | **Stage A on a worker**: a low-priority `Thread` (not a pool task: a ten-second build would hold a pool slot the hash jobs use), progress and cancel through a mutex-held record, latest wins, Mode 1's world-busy flag, install at the host's poll, the stepped fallback | World; Rendering's `SimHost` lines (a grant) | 2 days | step 2; the Mode 1/2 decision |
| 4 | **Stage B as a record** (the owed stepped start): first as slices on the main thread in the same prefetch (stepped == unstepped, golden unmoved), then the explicit context for `NC`/arena, then on the worker | World; Simulation's grant for `sim/core/planet_load.gd` and `sim.gd`'s world piece | 5 to 8 days | steps 2 and 3 |
| 5 | **LAN and online**: the prepare message, the planet digest part and message, PROTO 12, the rows of check 2 | Netcode (World's digest) | 2 to 3 days | step 1 |
| 6 | **The loading and setup surfaces**: progress read from the worker; the demo held while a build runs (Mode 1); the "getting ready" card when Start is pressed before the build is done | UI, Rendering | 2 days | the Mode 1 decision |
| 7 | Parallel pieces inside stage A (the field bake's nodes are independent: a node a step), merged in node order, the "many threads" case of check 1 | World | 2 to 3 days, later | steps 3 and the check |

Total World time about 3 to 4 weeks of work, spread over the physics stack's gates; the first player-felt result is step 3 (a planet made while the player chooses, up to the choice time), the large one is step 4. Nothing here waits on the physics stack, but step 4 changes the world piece of `beginMatch` and so moves with Simulation's gates; it queues behind the physics landings for the gates.

## 7. What it does not do (honest limits)

- A player who presses Start within a second of choosing still waits for the rest of the build and sees the loading screen with a real progress bar. The cut removes the wait only up to the time spent choosing, which is why the choice is announced as early as it is known.
- The sim tick stays on one thread. Only the build, which is a pure function of its inputs, moves.
- Mode 1 freezes the demo behind the menu while a big build runs. If that is refused, Mode 2 is the price and the date moves.
- Costs and days above are estimates until step 0 is read; step 0 is the first thing to run when the EP says go.

## 8. Questions for the EP

1. **Mode 1 or Mode 2** (section 3.2): is the demo behind the menu allowed to stand still while a big planet builds? (Orb's rule: no dissolves, no fades; a cut to a still or a held last frame.)
2. **A yes to the planet digest part in the hello** and the prepare message (Netcode's, PROTO 12).
3. **A yes to step 0 now** (World alone, main thread only, no behaviour change), since it settles the estimates for steps 2 to 4.
