# fall-flight: records (GB-019)

Simulation, 2026-12-11. The park is `docs/sim/pending/fall-flight/`. Every run was on scratch trees cut on main 2328eccf1:
- **ff2:** fall-flight;
- **ff3:** the same core with the check's final comparison;
- **co:** roof-start-setup, fall-flight and Encounter's roof-send-horde (b250d602, 645ee2d4, 6e92347c).

Main since 2328eccf1 (to 625fe3b6e) touched no file in `sim/core` or `data/fight`, and both parks apply there.

Every Godot run went through the tree's own `tools/godot-run.sh`, headless, with a fresh `ORB_RUN_DATA`, at most 3 at once. Long lanes ran at below-normal priority. The scripts are in `scripts/`.

## Gates (logs/)

| Run | Tree | Result |
| :--- | :--- | :--- |
| `g_horde` horde_check (Encounter) | ff2 | 229 checks, 0 failed (531 s) |
| `g_lone` horde_lone_check | ff2 | 0 failed |
| `g_body` horde_body_check | ff2 | 0 failed |
| `g_build`, `g_build_neg` horde_build_check, negative control | ff2 | 0 failed; the control catches |
| `g_jump`, `g_jump_neg` horde_gates --jump-row, negative control | ff2 | 0 failed; the control catches |
| `g_split`, `g_split_neg` load_split, negative control | ff2 | ok; 3 of 3 breaks caught |
| `g_sound` horde_sound_check (Audio) | ff2 | 0 failed |
| `g_parity` parity | ff2 | passed (999 s) |
| `golden_cold` golden.gd | ff2 | main's file byte for byte, sha256 ad8cf006c21b0573608e8da25e6afe4ebbb32a7994b8c583f243d69323b4554c |
| `h_ci` fall_flight_check (CI) | ff3 | 0 failed, 0 SCRIPT ERROR (460 s on this loaded PC) |
| `h_neg` --negative-control | ff3 | every nudged flight differs (5 of 5) |
| `h_full` --full | ff3 | 0 failed (1,780 s) |
| `c_build` horde_build_check, with the roof-start row | co | 0 failed; the first tick, with Encounter's own first-tick read, moves seat 0 by 0.0 |
| `c_horde` horde_check, with Encounter's T18 roof rows | co | 237 checks, 0 failed |
| `c_full` fall_flight_check --full | co | 0 failed: two ROOF SMASH flights carried, the same as in place (one with a building hit) |
| `p_held4` --probe=0,1 | ff3 | the one flight whose whole match parts: where and why (below) |
| `n_*`: check-workflows, -paths, -shell, ci-budgets, lint-determinism, lint-godot-launch, both ratchets, validate, validate --self-test | ff3 | all ok; validate 0 errors (its 2 warnings are main's); self-test 10,535 of 10,535; two-fighter ratchet 334, as on main |

## The one flight whose whole match parts

At touch 0, the first heavy (an UPPERCUT carried from place 2 to slot 5) lands 165 ticks after the carry and digs a crater of radius 245.
- **The same in both:** the flier, the crater, the ground, the buildings and the flight's events.
- **What differs:** the pack bodies in places 3 and 4 (220 and 488 units off) read the new ground a tick apart. In its place, the flier steps in slot 2, before them, so they meet the crater on the landing tick. In slot 5 it steps last, so they meet it on the next tick.
- **Slot order decides this today too:** a flier from place 4 would leave places 2 and 3 a tick behind its crater. 26 of the 27 flights kept the whole match byte for byte to the landing.

**Row 3 also holds the refills in both matches once the carry is made.** In the carried match the place is free, and a wave would refill it while the body flies. That's GB-019's point, but it isn't part of the flight, so holding it keeps the comparison on the flight alone.
