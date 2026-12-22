# What a desktop-only game unlocks for performance (paper plan, ADR 0016)

Performance and Platform, 2026-12-21, for the EP. **Paper only: no runs, nothing built.** Numbers are from the notes named beside them; every "would" is a plan, not a result. The machine-class figures are scaled estimates (ADR 0013: no target machine).

Baseline that is already true and needs no work: the same match is **3.3 ms p50 / 5.0 p95 native against 6.4 / 13.8 on the web** (card, `desktop-boot-2026-10-27.md`; time to playable 5 s warm, 15 s cold, against 22 s on the web).

## The rule every thread item follows (ADR 0016 item 4)

A worker may only (a) compute a **pure function of inputs that nobody changes meanwhile** (a seed, a copied snapshot, a data file) and hand the result back by value, or (b) read a **copy** of sim state. It never reads live sim state, never writes it, never draws from the sim's seeded RNG, and never touches nodes or the rendering server. If the result reaches the sim, it is **applied at a point the sim waits on** (a loading step, or a tick the sim stalls at until the job is done): never "whenever it finishes", because finish time differs between machines and online peers would drift. Proof for each item: hash of the result built threaded equals the hash built on the main thread, in the nightly. Already in the game: Netcode hashes a snapshot on `WorkerThreadPool` (`net/session.gd:629`); that is the pattern.

## 1. What can run off the main thread, ranked by what Orb would feel

| # | Job | What Orb feels | Safe how | Honest limit |
| :-- | :-- | :-- | :-- | :-- |
| 1 | **Planet build** (`WorldPlanet.make`: 1.1 s native, 1.7 s on gen 2; grows with area) | A loading bar that moves instead of a frozen window; big planets become possible | Pure function of the seed; build into private arrays, install at the load step | Needs a check that nothing in it fills a shared static cache lazily (field cache, math tables): that is a race. The cache file write is the only part that needs a lock or the main thread |
| 2 | **Turn / ring re-lay data** (the data half of the camera-turn swap: heights, field reads, the warm tick's arrays) | Fewer hitches when the fight swings round the planet | Compute next slice from an immutable copy of the field; swap on the frame | The swap frame was 59% node churn (`arena-turn-2026-10-23.md`): **only the data share moves**, the nodes stay on main. Split not re-measured since the tile ground |
| 3 | **Ground tile fill** (corrected 2026-12-21: not mesh arrays; a time-boxed fill of tile layers, 3.0 ms of a 4 ms tile cost, see `native-readings-2026-12-21.md` section 3; mashcity view update is 11 ms today against 6.5 in October) | The biggest per-frame cost in the city; most of what a slow machine feels | Build vertex arrays on a worker; main only uploads | **Unknown split** between array math (movable) and node and draw work (not). First step is a timer split, headless, no window needed |
| 4 | **Boot: script and scene loading** (script load 2.5 s is the floor of a native start; `ResourceLoader.load_threaded_request` is not used anywhere today) | The first window shows and animates while the rest loads | Loading only; no sim state | The cold start's 15 s is mostly shader compile frames in the driver (1 to 2 s each): a Forward+ tier compiles pipelines differently, so that figure must be re-measured, not assumed |
| 5 | **Audio warm-up** (building the sound bank's variants: `audio-warm-async-*` notes) | No missing or late first sounds (cues skipped at start) | Pure data into buffers; hand back at a frame | The web's worst audio bug (a stall over 40 ms starves the web audio worklet, `impact-stutter.md`) simply does not exist natively: the mixer has its own thread. That whole class retires |
| 6 | **Netcode and records**: state hashes (done), replay and desync dumps, save files, the field cache's disk write | Nothing directly; keeps frames flat online | Copy then write | Cheap to do, small win |
| 7 | **Particles** | Almost nothing | Would need a double-buffered copy of sim state | Live count is at most 85 in staged scenes; **leave it on main** |

**Not on the list: the sim tick itself.** Splitting bodies across threads changes the order of float work and breaks the hash. The sim stays one thread; only its consumers (render, hash, save) move.

## 2. Memory headroom

- The web page's limit (a few GB, 495 to 537 MB used) is gone; native is 64-bit and limited by the player's RAM and video memory.
- **Memory was never what stopped bigger planets.** Gen 2 added under 20 MB (`gen2-bench-2026-10-26.md`). **Time did**: build time and the ring and tile cost scale with area. So bigger planets and cities are unlocked by items 1 to 3 above, not by RAM.
- Video memory today is 73 to 91 MB against a **256 MB provisional ceiling that was written for the web**. A Forward+ high tier (ADR 0016 item 2) will raise it; the number is set when minimum specs are set.
- Not measured: the **native process's memory**. The web counters read 0 or the page's heap. Native can read the engine's static-memory and video-memory monitors headless. Plan: one native run per planet size to get bytes per size, then say where the real ceiling is.

## 3. GDExtension sim core: worth weighing, not yet worth starting

- ADR 0001's revisit line was "rollback needs 8 ticks inside 3 ms; fallback is a C++ core that can also export to the web". **The web half of that reason is gone**; the speed half is not.
- Today's reading of that line: city Pile-On tick is **1.6 to 2.1 ms** (13-body 1.8) against a 1.0 ms p99 line written for the October duel. Eight ticks at 13 bodies is 8 x 1.82 = about 14.6 ms on this PC (against the 3 ms line), plus take and restore (1.28 and 0.99 ms), and about 2.5 times that on a laptop class (estimate, `light-setup-2026-12-20.md` section 3b). A real rollback rarely replays all 8, but the line as written is already crossed for Pile-On.
- **What it would cost:** a C++ toolchain on Windows, Linux (Deck) and macOS (arm64 and x86); a third implementation to keep in parity beside the JS oracle and GDScript; **float determinism across compilers** (fused multiply-add contraction on ARM is on by default and must be forced off, or the M1 friend copy diverges from the PC); the boundary cost where the director and render read sim state through GDScript.
- **What it would buy:** commonly several-fold on tight numeric loops (a guess; not measured here).
- **Recommendation:** do the cheap wins first (slimmer parked and away bodies in the tick and snapshot; Encounter's +26 to 29% tick cost), then re-read. Gate to decide: if city Pile-On still reads over 1.0 ms p99 after those, spend a small proof: **one pure hot function in C++, hash-equal to GDScript over the nightly seeds, with its speed read**. No wider port before that proof.

## 4. What retires, and the replacement frame measure

**Retire (as player-facing gates; keep the files as history):** first-load size (14.4 MB, 15 MB limit) and start-to-first-frame (web), page-load notes and `load-probe` / `load-report`, the web template and shader-specialization work, the browser memory rows (page process, whole browser), the T1 / T2 / T3 throttle tiers as budget tiers (they were a stand-in for a CPU we can now measure; T3 phone is already parked by ADR 0011), the phone and full-screen web notes, and the browser online path.

**Keep until the capture tooling has a native path (ADR 0016 item 3):** `frame-bench.mjs`, `make-audit-sites.mjs` and the web exports, only as the picture and look-gate tool and as a cheap draw-call and primitive counter. Their frame times no longer gate anything.

**Replacement: a native bench.** It already exists: the game's own `--bench` prints frame, view update, tick, render and draw-call stats and the hash (`desktop-boot-2026-10-27.md`). What it adds over the web bench: **GPU render time per frame** (`viewport_get_measured_render_time_gpu`; the web could not read it), real process memory, and a Linux and macOS read once those builds exist. What it needs:

1. **A window.** Headless gives a dummy GPU and 64 x 64. The 10-27 reading used a window placed off-screen, below normal priority, stopped by PID. That conflicts with the standing "no Godot windows" rule: **needs the EP's and Orb's word** for a bench-only window, launched only through `tools/godot-run.sh`, one at a time, time-limited, with the quiet check first.
2. Staged scenes (mashcity, Pile-On, beam, rotation) as arguments, not only the AI match: the stage hooks exist in `scratch-hooks/` for the native headless timers; they need the windowed variant.
3. Exact rows (draw calls, primitives) **re-baselined**: a Forward+ tier changes them; the Compatibility tier should match the web.
4. The budgets table rewritten for desktop with a quiet named machine as the only absolute gate, and ratios (commit over parent) everywhere else, as now.

## Order I would do it in (when the hold lifts)

1. Native memory and the timer split of the tile ground (headless, small): decides items 2 and 3 and the memory ceiling.
2. Planet build on a worker, with the hash-equality test (largest felt win, simplest rule).
3. Native bench with a window (after the EP's word), so the Forward+ tier is measured before it is built.
4. Boot loading and audio warm-up threads.
5. The GDExtension proof, only if the gate in section 3 still trips.

Owners: World (planet make, turn data), Rendering (tile ground, boot), Audio (warm-up), Netcode (records), Simulation (the sim stays single-threaded; the proof if any), Tools (bench launcher, web retirement), Performance (the bench, budgets rewrite, hash-equality gates).
