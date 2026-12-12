# store_near_rows_check: more rows for Rendering's store-near patch (World, 2026-12-12)

Answer to the review: **yes, with rows.** The patch is bit-identical on every case I could build, and the sim cannot read it. The rows below add what `store_near_check` does not cover. Apply after `docs/rendering/pending/line-marks/store-near.patch`.

| File | What |
| :--- | :--- |
| `store-near-rows.patch` | `sim/world/tools/store_near_rows_check.gd` (new, with its `.uid`) and one line in `tools/world-checks.json` (Tools': a grant) |
| `results.txt` | both checks' output, the negative control and two mutations |

## 1. Bit-identical?

By reading `_scan` against `_near` kind by kind, and by the rows: **yes, for every kind the store holds.**

| Kind | Reach in `_scan` | Reach in `_near` | |
| :--- | :--- | :--- | :--- |
| Crater, merged mark (bowl, rim, apron, the level floor's weight) | `u < 2`, u = distance / radius | 2 radii | the same |
| Scorch, heap | `u < 1` | 1 radius | the same |
| Trench, scar: groove | within 1 half width | 1.6 half widths | wider |
| Trench, scar: lip | within 1.6 half widths, only if it has a lip | 1.6 half widths | the same |
| Crack | adds no height | skipped | the same |

- Both measure in straight lines in space (chords), never arcs, so a point's distance to the cell's middle plus the cell's half diagonal (plus a unit) can only over-include. A record left out adds exactly nothing, because each kind's own test fails before it adds anything, and the short list keeps the records in their order, so every sum adds in the same order.
- **`marksLessCarried` was also restructured** (one pass in place of the peek scan and the second scan). `store_near_check` compares the new code with itself, short list against whole box, so it could not show the restructure is the same. **New row:** the old two scans, rebuilt exactly from the new scan with the guard off, against the new read at 5,000 points, the whole read taken at 544 of them: 0 differ.
- **The seam:** the store reads planet directions, so there is no seam in it; its analogue is a box boundary. **New row:** points on, and 1e-9, 1e-6 and 0.01 either side of, the short lists' and the grid's box planes round all three axes: 1,008 points, 0 differ.
- **After a rollback:** a rebuilt index starts with no lists. Rows: the store cut back and refilled to the same count with other records (the same count, a different hash): 0 differ of 500, as well as `store_near_check`'s own rollback row.
- **All three planet sizes:** small (R 13,038), medium (24,446), big (48,892), 2,500 points each, 0 differ.
- **Other new rows:** reaches larger than the grid box (craters of 1,500 to 6,000, a 6,000 unit trench with a lip, heaps); a point at 0.5 to 2 times each kind's reach (1,368 points); a record superseded after the lists were built, by a record that covers it and by one that does not; `partsX` with a record skipped; a dense cluster of overlapping bowls with the level floors on.
- **Roof pits:** the store has no such kind. A roof send's street landing is an ordinary crater record, and its house leaves a heap in the terrain's own arrays, not the store; both are covered as craters.

**What the rows can catch that the first check could not:** with the trench's lip reach cut from 1.6 to 1.0 half widths, `store_near_check` still passes (its trenches are 8 units wide, so a random point almost never lands in the lip's band) and the reach-edge row fails. A crater reach cut to 1.8 radii fails both. The negative control (a list loses its last record) fails all 12 rows.

## 2. Stale, or read by the sim?

**Neither.**
- **By the sim: no.** The three changed reads (`bowlsAt`, `marksLessCarried`, `partsX`/`parts`) are called only from `render/core/ground_field.gd`, `tile_field.gd` and `tile_ground.gd`, and by checks. The sim's reads are `heightDelta` and `heightDeltaX`, which pass `near` false. A row proves the sim's read builds no list.
- **Stale: no.** The lists live in the derived index. Every record added extends the lists of every grid box its reach touches, and a short list is carried on from where it stopped whenever its box's list has grown, so a new record is always considered. A record superseded later may stay in a short list, but `_scan` skips superseded records itself, so the answer is the same (a row builds the case where the superseder does not cover the old record's boxes). A rollback or a record swap changes the store's count or hash and the index is rebuilt without lists; nothing else writes a record in place (the only writes are `swapBlocks`, which drops the index, and a new match's empty store).
- **Cost:** the lists exist only for grid boxes holding more than 8 records, so memory follows the cratered ground the picture has looked at.

## 3. SimField._reachOf and the trench's lip

**Right as shipped, and it is Simulation's file to fix.** Both writers of a trench pass no lip (`crater.gd` lines 291 and 739: `0.0`), and nothing writes a scar, so no shipped record has a lip. `SimField._reachOf` (`sim/core/field.gd`) would under-reach a lipped trench by 1.6 over 1, so its memos would keep a stale column in the lip's band if one were ever written. The same function returns a record's slot 8 for a heap or a merged mark, which is a time there, not a reach (nothing writes either yet). The clean fix is one reach function in `WorldStore` (World's, where the lip is defined) that `SimField` calls; I have not built it.
