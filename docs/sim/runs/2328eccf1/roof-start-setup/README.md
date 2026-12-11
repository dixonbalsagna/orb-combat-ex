# roof-start-setup: records

Simulation, 2026-12-11. The park is `docs/sim/pending/roof-start-setup/`. The runs were on scratch trees cut on main 2328eccf1, each through `tools/godot-run.sh`, headless, with a fresh `ORB_RUN_DATA`.

| Run | Tree | Result |
| :--- | :--- | :--- |
| `logs/rs_build.txt` horde_build_check | roof-start-setup alone | 0 failed, 0 SCRIPT ERROR. The roof start row: x 76350 to 74930, 10 houses in reach; the first tick moves seat 0 by 0.0 |
| `logs/c_build.txt` horde_build_check | roof-start-setup, fall-flight and Encounter's roof-send-horde | 0 failed. With Encounter's first-tick `_roofStart` in, the first tick still moves seat 0 by 0.0: their read finds the same spot |

Encounter's horde_check on that combined tree: 237 checks, 0 failed (`docs/sim/runs/2328eccf1/fall-flight/logs/c_horde.txt`).
