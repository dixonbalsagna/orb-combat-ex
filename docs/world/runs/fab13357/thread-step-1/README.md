# Park: thread step 1 (World, 2026-12-21)

World's park, no grants. `git apply --check` is clean on main fab133578. Plan: docs/world/thread-step-grants.md (Route A: pure copies).

- `sim/world/pure.gd` (`WorldPure`): `pow`, `square`, `halfX`, `halfZ`, `meets`, the same bits as `SimDetMath.pow` and `SimBox`'s reads, with no statics written. The build's seven call sites use them: planet.gd, climate.gd, rivers.gd, settlements.gd (pow), lanes.gd, landmarks.gd (box reads).
- `sim/world/tools/pure_check.gd` (in the run list, 12 s): 20,008 pow pairs and 20,000 footprints (13,333 turned) bit for bit; two controls (a pow copy one step off, a point moved 3 units) are seen; a worker thread runs `WorldPure.pow` while the main thread hammers `SimDetMath.pow`'s memo, and its answers equal the reference; WorldPure leaves SimBox's slots and pow's memo as they were.
- `tools/world-statics.mjs` and `tools/world-statics.json`: every `static var` in the 20 modules a build runs, with a kind (177 data, 44 memo, 20 bind, 15 slot, 38 override, 4 counter, 0 unreviewed). A new static in those files fails `node tools/world-checks.mjs --verify` (so the CI world job) until it has a kind. Self-test rows with controls in `tools/world-checks-selftest.mjs`.
- `tools/world-checks.json`: pure_check in run (12 s).

Proof: parity golden passed; world_step_check, planet_cache, places_cache, everywhere, lanes_laid, landmarks, city_landmarks, far_streets 0 failed; `world-checks.mjs --verify` ok (132); self-test ok (26).

Not here: `planet_thread_check` with its worker rows waits for step 2 (the isolation), since a worker can't build yet; the planet digest and PROTO 12 are Netcode's.
