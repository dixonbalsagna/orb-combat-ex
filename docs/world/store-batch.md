# Faster mark-store reads, and reads for many points at once (World, 2026-12-20)

For Rendering and Simulation. The park is `docs/world/pending/store-batch/`. The cause is in `docs/perf/rotation-drops-2026-12-19.md`: while the line turns, every frame reads fresh ground, so nothing kept by column or by frame helps.

## What changed in `WorldStore`

1. **Every scan reads only the records that can reach its point.** A box's records are packed once (place and reach), and a quick distance test drops the rest before the scan. The pack lives in the store's derived index, grows with the store and is dropped with the index. It does not depend on the line, so a turning frame costs what a still one does. The sim's own reads (`heightDelta`, so `SimField.col`) get this too, with no change outside `WorldStore`.
2. **The level floor reads the field only where its lift is used.** With craters only cutting, `marksLessCarried` read the field at every point inside a floor and then threw the answer away.
3. **Two batch reads**, below.

Nothing hashed changes, and every read gives the bits it gave before.

## API for Rendering

```gdscript
WorldStore.marksLessCarriedBatch(S, at: PackedFloat64Array) -> PackedFloat64Array
WorldStore.bowlsAtBatch(S, at: PackedFloat64Array) -> PackedFloat64Array
```

- `at` is three numbers a point, the unit direction: `at.append(d.x); at.append(d.y); at.append(d.z)`.
- The answer is one number a point, in the order given: the bits `marksLessCarried` or `bowlsAt` gives for that point.
- Any number of points, in any order. Neighbouring points in one 1,024 unit box share a lookup, so a line or a set of bodies in order is the cheap case.
- After `marksLessCarriedBatch`, `WorldStore.fellBack` says whether any point took the whole read.
- Read only. No state to keep, nothing to invalidate.

**Where to use it.** The single reads are faster without any change. The batch is for the sight line while the line turns (`RenderTileGround._profile`, the `is_nan(u0)` path: gather the 64 directions whose ground is at or above 0, then ask once) and, if it helps, the bowl reads under the bodies. The kept-by-column path (`RenderLineMarks`) stays as it is.

The single `marksLessCarried` and `bowlsAt` still keep their short lists by 128 unit box, which pay when a still view reads the same boxes again. On a turning line they are built and not used again; the batch does not build them.

## Check

`sim/world/tools/store_batch_check.gd`: single reads, `parts`, `heightDelta`, `heightDeltaX` and both batch reads against the whole scan of the box, on crowded ground in a city, with the level floors off, on and only cutting, while the store grows, after a rollback and after a swap of two blocks. `--negative-control` drops a record from every pack and the rows fail.
