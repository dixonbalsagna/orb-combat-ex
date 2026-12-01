# Golden window 2: the target re-certified on 9822a08f (Simulation, 2026-12-01)

**For the EP's gate of window 2.** This replaces `docs/sim/runs/c7fe144f/window2-target/golden-target.json` (`72863662…`). It's certified on main 9822a08f plus the window's six pieces: the same file from a cold and a warm data folder, and parity passes against it.

`golden-target.json`, sha256 `7790cd697bbf34733f15252065c01fd34afeeacaa35f052363dd3c1c9b4e91dd`. It goes to `sim/core/test/golden.json`.

## What moved since 72863662, and why: one line

**`matches[8]`, default seed 11 on the arena: its light digest went from `87eec177dcb46459` to `42ea0f93b313004f`.** Nothing else moved: no checkpoint, no final state, no other entry (`records/golden-vs-72863662.diff`, `records/moves_vs_72863662.txt`).

- **The tick.** A probe played the golden's seed 11 match tick by tick on both trees (`records/w2_light_probe.gd.txt`):
  - A is c7fe144f plus the pieces, the tree that recorded 72863662.
  - B is the EP's gate tree, 9822a08f plus the six.
  - Each reproduced its whole light digest. **They differ on one tick, 38221 (9:33).**
- **What differs at that tick.** The protagonist survives a finisher contest on both trees, but the survival chance the feed line and the `finisher_contest` event carry is **37% on A and 17% on B** (`records/tick-38221-A-vs-B.txt`).
- **Why.** `data/combat/finishers.json` `contest.tiltAfter` went from 480 to 360 in 23f4848b. That's Game Design's **L2**, the contest tilt from 6:00 (`docs/design/wave1-balance-read.md`: "What 23f4848b carries: ... L2").
  - At 573.5 s the tilt starts 2 minutes sooner, at 0.10 a minute: exactly 0.20 off the chance.
  - **Intended.**
- **Why only the light digest moves.** The contest takes one draw either way (`S.rng.next()`, survived if the draw is under the chance), and it fell under both. So the state is the same at every checkpoint; only the chance printed in the feed and the event differs.
- **Why main alone didn't show it.** On main its seed 11 match takes another path: the window's computer-aim moves it from tick 4,560, and the length values end it by KO at 42,499. On the window's path that late contest is reached; on main's it isn't. The light digest is the only place the reported chance shows.

## The tree

The EP's gate tree, copied to a scratch folder and read there (not edited). Its files against a clean export of 9822a08f are exactly the six pieces and the golden; the rest is the gate's own `.git`, `.godot` and import files.

| Piece | Files it changes |
| :--- | :--- |
| no-overlap and its Tools grant | `sim/world/plan.gd`, `planet_world.gd`, the world checks and `overlap_check.gd`, `tools/world-checks.json` |
| computer-aim | `sim/director/beam_move.gd`, `tools/neutral_aim_check.gd` |
| length-proposed (L1 and L3) | `data/fight/wounds.json` |
| the planet seed (4) | `sim/core/tools/golden_recipes.gd` |
| after-count | `render/core/particle_view.gd` |

## Certification

Every run went through `tools/godot-run.sh`, below normal, one Godot job at a time. The PC was busy, so the run times are not measurements.

| Run | Result |
| :--- | :--- |
| the golden from a fresh data folder (cold), then again in the same folder (warm) | **one file**, sha256 `7790cd69…`, the same file the EP's gate regenerated |
| against 72863662 | one line: `matches[8]` light |
| parity through `tools/gate.mjs`, against it | **exit 0, 89 rows, 0 FAIL, golden check passed** |

The rest of 72863662's account still holds: which piece moves which entry is in `docs/sim/runs/c7fe144f/window2-target/README.md`. Rendering's 15, including `after_check` with after-count, are the EP's gate's.

## Records

`records/`:
- `light-probe.log` and `tick-38221-A-vs-B.txt`: the probe on both trees, and the tick where they part;
- `recert.log`, `golden_cold.txt`, `golden_warm.txt` and `parity.txt`: the certification;
- `golden-vs-72863662.diff` and `moves_vs_72863662.txt`: what moved;
- the probe and run scripts, as `.txt`.
