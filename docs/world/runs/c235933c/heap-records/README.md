# heap-records (World, 2026-12-18): rubble heaps as planet records

The EP's go on [heaps-as-records.md](../../heaps-as-records.md), back rows included. **Re-cut 2026-12-21 on 4f70a7572** (only `tools/world-checks.json` moved, with `strength_take_check`; the rest is the 20 December cut, checked on f0c230c2f). Batch 2's whole list applies in its order with this patch in place. Cut first 2026-12-20 on f0c230c2f (the old patch no longer fitted `store.gd` after `store-batch`). Applies on main alone and after the five parks (`flat-buildings`, `sea-buildings`, `city-landmarks`, `sea-cost`, `ground-buildings`). Netcode's `heap-records-grant` still applies and goes in the same push.

    git -c core.autocrlf=false apply docs/world/pending/heap-records/heap-records.patch

## The change (behind `craters.json` `globe.heapRecords`, off on main)

- A fallen house lays one `KIND_HEAP` record at its own planet point: the strip mound's size (height and slope), round, **from any row**. Its radius stops at the nearest standing house's footprint, so no neighbour is lifted.
- **Sized on the ground, not on the strip map** (new in this re-cut): a house far to the side is wider on the map than it is (`flat-buildings`), so the radius is its width x cos of its angle from the first line, and a neighbour's clearance is narrowed the same way. Right with or without `flat-buildings`.
- Overlapping heaps take the taller. A later crater removes what lies in its bowl (eased back to 1.2 radii).
- "Is this rubble?" reads the records too (the surface class and the landing kinds, `contact.gd`).
- Off: the strip, as before. The hand-made arena and gen 1 and 2 worlds keep the strip either way.
- In a replay's data hash when on. Trial row `heap_records`. No golden moves on main.

## The cost

A ground read with a town's houses down, on top of the store's short lists (`store-batch`): 4.5 us with 40 heaps, 5.4 us with 170 (6.0 reading the whole box); the rubble read 4.1 and 4.4 us, and it now takes the same short list. The first measure, before the short lists, was 3.6 to 10.3 us at 164 to 180 records, and a sim step was no slower.

## What Rendering needs

1. **The rubble's brown colour.** `GroundField` and `ground.gdshaderinc` take it from `S.rubble` by column (column 17, `heap_at`), which is empty with the switch on. It should come from the `KIND_HEAP` records (the ground's mark table is the natural carrier): each has `px, py, pz` (the planet point), radius at slot 4, height at slot 5. A later crater (index greater) whose bowl covers a point removes it there (`WorldStore.rubbleAt` is the rule in code).
2. **The drawing in depth** (`GroundField._rubble_depths`, the extrusion): with records nothing needs drawing in depth; the heap is round in the ground's own shape, which the tiles already carry.
3. **The look.** New heaps are low (37 to 300 units) and wide: **without the colour they barely show.**

**So I recommend the trial row goes on in Orb's state together with Rendering's colour, not before.** Until then Orb would see flattened streets with almost no rubble.

## Checked (re-cut, scratch copies of f0c230c2f)

- **Main + this patch + Netcode's grant:** `parity.gd` golden passed (no golden move); the heap, store-batch, store, store-near, store-near-rows, crater-flatten and globe checks, 0 failed; the data job's 43 node steps, 0 failed; content screen, `world-checks --verify` and `trial-switches --check` ok.
- **After the five parks:** the heap, flat-buildings, landmarks-cache, bury and store-batch checks, 0 failed.
- **The same in Orb's state** (`orb-state.mjs`: 46 keys, 0 wrong): the heap, store-batch, crater-flatten, globe, landmarks-cache, memory-model, surface-follow and flat-buildings checks, 0 failed.
- `heap_records_check` has two new rows: a house far to the side (cos 0.70: radius 152, true width 152, 0 of 27 neighbours lifted), and 2,000 points among 50 records reading the same bits through the short lists and the batch read as through the whole box. Negative control: 8 rows fail.

## Look gate (Orb's state, one web build; from the first cut, not re-shot: near streets are unchanged)

A town street flattened at tick 30, then the course turned 30 degrees about it.

- Before | after, [after the turn](../../img/heap-records/heaps-normal-t00230.png) (and [reduced](../../img/heap-records/heaps-reduced-t00230.png)); [after the fall](../../img/heap-records/heaps-normal-t00100.png). **Before: the strip's rubble is left as a long brown slab through the town and over standing houses.** After: none.
- [From above](../../img/heap-records/heaps-from-above.png) (ground height, house footprints in blue): off, one slab where the street was; on, a heap under each house.
- Flash: all four clips pass.

## Play, to know about

Heaps now lie where the houses stood. The strip laid them on the fighters' own line whatever the house's depth, so with the switch on **fighters meet rubble less often**: only where a heap reaches the line. A campaign's worn place at a match's start is still laid on the strip (it is built before the line exists).
