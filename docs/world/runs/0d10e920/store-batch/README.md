# Park: faster mark-store reads and a batch read (World, 2026-12-20)

The EP's brief on the camera-turn frame drops (`docs/perf/rotation-drops-2026-12-19.md`). API for Rendering: `docs/world/store-batch.md`.

**Apply:** `git apply docs/world/pending/store-batch/store-batch.patch`. It applies to main at 0d10e920d, and on top of the five parked World patches (flat-buildings, sea-buildings, city-landmarks, sea-cost, ground-buildings). No grant needed: `sim/world/store.gd`, a new check, and its line in `tools/world-checks.json`.

**Nothing moves:** every read gives the bits it gave before (checked against main's `store.gd` at 24,000 points over six switch mixes), and the golden check passes.

**Speed, a point on a turning line, microseconds** (rough: this PC was about 80% busy; `results.txt`):

| Records (in the fullest box) | Sight line today | Same call after | Batch | `heightDelta` today, after |
| ---: | ---: | ---: | ---: | ---: |
| 95 (37) | 28 | 9 | 6 | 13, 10 |
| 300 (72) | 40 | 15 | 10 | 32, 17 |
| 1,500 (363) | 91 | 50 | 29 | 117, 35 |

At 95 records, Rendering's 62 reads go from about 1.7 ms a frame to 0.5 ms with no change of theirs, and 0.4 ms with the batch.

**Not measured:** whole frames in Performance's turning scene, and `SimField.col` itself (it gains by what `heightDelta` gains; its field read and records are as before).

**Check:** `store_batch_check` (19 rows; negative control fails 15). About 40 s on this PC.
