# swing-index: the swing tick's cost under a turning line (Simulation, 2026-12-21)

Performance's cause 2 (`docs/perf/rotation-drops-2026-12-19.md`): the sim costs 1.0 to 1.4 ms more a tick-frame under a turning line in a city, and the swing tick is 0.6 to 1.0 ms of it. This park cuts what the swing tick recomputed and didn't need to, with every hash unchanged. A small juggle touch rides along: Combat's SPIN_AT and Animation's floor find.

Cut on 47a568934 (`swing-index.patch`, `grant-tools.patch`) and 4e0528091 (`juggle-touch.patch`). All three apply on 1b9da65de and on ac670f267. Gates: `docs/sim/runs/47a568934/swing-index/gates.txt`. The design is in `docs/architecture/swing-pose-index.md` (in the patch).

## The patches

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `swing-index.patch` | 0ddbf8a1 | `sim/core/swing.gd`; `sim/core/tools/pose_index_check.gd` (new); `docs/architecture/swing-pose-index.md` (new) | Simulation's |
| `grant-tools.patch` | 6e0aa316 | `.github/workflows/ci.yml`: the pose index check and its negative control, after the field static checks | **Tools' (a grant).** That job runs about 21 of its 30-minute budget; the check adds about 7 |
| `juggle-touch.patch` | 06f22332 | `sim/core/juggle.gd`, `sim/core/tools/juggle_check.gd` (a row), `docs/architecture/juggle.md` | Simulation's |

All apply with `git apply`; 0 CR bytes.

## What changes

**The swing index** (always on; no switch, since it changes no result):
- **The pose list's index.** Laying the swing's pose list walked every building's planet point against each centre (3,372 on the default world). Now the buildings sit in a fixed grid of the sphere: 384 cube-face cells, made once a match from `S.bDir`, which is never written and shared by snapshots. A list reads only the cells a centre can reach, then tests those buildings exactly as the walk did, in index order. Same list, bit for bit.
- **Standing, once.** Each body's standing (its floor read) is kept from the start of a swing tick until just before the line turns. It used to be read up to four times there.

**The juggle touch** (only with the juggle on):
- **SPIN_AT 1,800 → 400** (Combat). The juggle's sends are now 150 to 400 a second, so the tumble's 8 to 16 radians a second spreads across them again. rot isn't gameplay.
- **The ground before a face** (Animation's find: a broken body up to 17 units under its floor for a tick). A tick's path that dips under the ground just as it reaches a building's face used to be placed at the face's contact point, under the ground, for that tick. Now it lands at the face's foot.
  - The new juggle_check row reproduces it on HEAD's code: 6.98 under.
  - With the fix, 0.
  - Animation's own run (with Encounter's slice B) should confirm it's the same case.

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

**pose_index_check:**
- over 9,000 random sets of centres on three planets (reaches from nothing to past half the sphere), the index's list is the walk's;
- swinging city matches hash the same with and without the index;
- its negative control (cells with no radius) is caught;
- it passes in Orb's state too.

**juggle_check** with the touch: 0 failed in main's data and in Orb's state; its negative control is caught.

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
