# swing-index: the swing tick's cost under a turning line (Simulation, 2026-12-21)

Performance's cause 2 (`docs/perf/rotation-drops-2026-12-19.md`): the sim costs 1.0 to 1.4 ms more a tick-frame under a turning line in a city, and the swing tick is 0.6 to 1.0 ms of it. This park cuts what the swing tick recomputed and didn't need to, with every hash unchanged. (The juggle touch that rode along landed on its own as 349281e6c.)

Re-cut on 349281e6c (2026-12-21, the EP's lighter check for CI's budget); both patches apply on de0e9cb17. `swing.gd` is byte for byte the one gated on 47a568934; only the check and the design note changed. Gates: `docs/sim/runs/47a568934/swing-index/gates.txt` (the re-cut's runs at its end). The design is in `docs/architecture/swing-pose-index.md` (in the patch).

## The patches

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `swing-index.patch` | 8a6662eb | `sim/core/swing.gd`; `sim/core/tools/pose_index_check.gd` (new); `docs/architecture/swing-pose-index.md` (new) | Simulation's |
| `grant-tools.patch` | 8d631e94 | `.github/workflows/ci.yml`: the pose index check and its negative control, written after the field static checks in godot-states | **Tools' (a grant).** Tools places the two steps in whichever job has room (the EP: a CI job, not nightly). Locally the pair takes about 72 s: the check 56 to 60 s, its control 16 s |

All apply with `git apply`; 0 CR bytes.

## What changes

**The swing index** (always on; no switch, since it changes no result):
- **The pose list's index.** Laying the swing's pose list walked every building's planet point against each centre (3,372 on the default world). Now the buildings sit in a fixed grid of the sphere: 384 cube-face cells, made once a match from `S.bDir`, which is never written and shared by snapshots. A list reads only the cells a centre can reach, then tests those buildings exactly as the walk did, in index order. Same list, bit for bit.
- **Standing, once.** Each body's standing (its floor read) is kept from the start of a swing tick until just before the line turns. It used to be read up to four times there.

## Gates

All passed. The record is `docs/sim/runs/47a568934/swing-index/gates.txt`.

**Every hash is HEAD's:**
- the cross-machine hash trace (5 matches, 3,600 ticks), 307 lines, in main's data and in Orb's state;
- the city under a turning line (a duel and Pile-On, a 90-degree swing every 300 ticks), 241 lines, in both states;
- 16 AI matches;
- parity 90 ok, golden passed; determinism, plain and `--intro`;
- replay_xproc (both states) and its negative control;
- all 36 of CI's rollback and desync runs; all 32 render gates;
- load_split and its negative control.

**pose_index_check** (the gate ran the first cut: 3,000 sets a planet and a state hash every tick, about 7 minutes and as long again for its control):
- over 9,000 random sets of centres on three planets (reaches from nothing to past half the sphere), the index's list is the walk's;
- swinging city matches hash the same with and without the index;
- its negative control (cells with no radius) is caught;
- it passes in Orb's state too.

**The lighter check** (this patch, re-run on 349281e6c in main's data and in Orb's state):
- 1,000 sets a planet: 0 differ on all three (about 1.2 s a planet);
- the city matches compare the pose list every tick and the whole state's hash every 60 ticks: 0 differ (12 to 15 s a match, both runs; hashing every tick was 3.5 minutes of it);
- the negative control runs the default world's sets only: caught, 868 of 1,000 sets differ (16 s);
- the CI data job's 43 steps pass with both patches applied.

## What it saves

**Headless, a scratch-instrumented copy** (Orb's state, the densest city block, a 90-degree swing every 300 ticks; relative only, on a busy PC):

| | Pile-On, two seats | Duel |
| :--- | :--- | :--- |
| The swing tick a turning tick, HEAD | 0.52 ms | 0.75 ms |
| With the index and the standing cache | about 0.35 ms | about 0.64 ms |

**Performance's turn read** (`docs/perf/tools/pileon-chase`: two exported builds of 1b9da65de in Orb's state, with and without `swing-index.patch`; the city brawl, one and two seats, two runs each; 7 runs fell outside a quiet window and were re-run, so every counted run is VALID). Turning frames, ms:

| | One seat, HEAD | One seat, index | Two seats, HEAD | Two seats, index |
| :--- | ---: | ---: | ---: | ---: |
| The swing tick (`c_swingsim`), a frame | 0.70 | 0.60 | 1.19 | 0.98 |
| The same, a tick | 0.63 | 0.53 | 0.84 | 0.72 |
| The sim (`t_sim`), a frame | 3.02 | 3.02 | 5.10 | 4.52 |
| Median / p95 | 15.2 / 29.3 | 15.2 / 30.7 | 17.7 / 45.7 | 17.4 / 41.4 |
| Frames over 16.7 ms | 32.5% | 32.7% | 56.7% | 56.5% |

- **The swing tick is 14 to 18% cheaper**, 0.10 to 0.12 ms a tick. That's what the park claims.
- **The frames don't move.** The share over 16.7 ms is the same within the noise. Still frames, which this park can't touch, moved 3.7 points between the two-seat builds, so that's about the noise.
- **The turning frame's extra is mostly elsewhere:** VFX (+2.1 to +3.5 ms), the ground tiles (+1.1 to +1.5), the camera's keep-off and profile (`g_keepoff` +1.07, `g_profile` +0.55 to +0.69), and the sim's column re-reads (below).
- The full read is in the runs folder: `turn-read.txt`.

**What's left of the turning cost:**
- **The ground's column re-reads after each turn.** In Pile-On that's 10.4 a turning tick at 0.057 ms each, about 0.6 ms. They're inherent: once the line turns, every column is a new planet point.
- **The listed buildings' poses**, which are state.

A cheaper column read is the next cut. The EP has deferred it until after Orb's pre-alpha play and Performance's re-measure.
