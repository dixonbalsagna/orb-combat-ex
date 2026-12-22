# field-store-reach: the ground memo forgets every kind of record by its true reach (Simulation, 2026-12-21)

**The walls' lone-against-twin desync, found by Netcode (docs/net/runs/af27d5cf/walls/), was in SimField, not in the walls.** When a record joins the planet store, `SimField.storeGrew` forgets the memo's columns and building grounds the record can reach (`_clearColumns`, `_clearBuildings`, by `_reachOf`). `_reachOf` knew a crater and a scorch only:
- a heap and a merged mark read a trench's field (`o + 8`; for a heap that's its time), so a heap's cone forgot about two columns;
- a beam scar was a point, not a segment;
- a trench stopped at its half width, short of its bank (the lip's outer edge, 1.6 half widths).

So a state stepped alone kept the old ground round a new heap. Two states stepped in turn, or a rollback's restore, lay the memo whole, so they read it right. In Netcode's repro, RIVAL comes down from a flight onto a heap's flank at tick 269 and stands at 344.31 alone against 345.32 on both peers. The walls only brought him there. Because the memo is the process's and the renderer reads the ground through it too, two PCs could read a new heap's ground differently. Heap records are on in Orb's state (off on main and in tonight's Orb's copy).

## The fix

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `field-store-reach.patch` | 70773062 | `sim/core/field.gd`, `sim/core/tools/field_static_check.gd` | Simulation's |

- `_reachOf` takes the store's own reach by kind, as `WorldStore`'s near lists do: a crater or a merged mark REACH_R radii, a scorch or a heap its radius, a trench or a scar its lip's outer edge. A scar is a segment in `_clearColumns` and `_clearBuildings`, as a trench is.
- `SimField.reachBlind` (tests only): a record reaches nothing past its point, for the check's negative control.
- No data, no hashed field, no CI step. With every read now the ground read whole, nothing that was right moves.

## The check: field_static_check gains two rows (CI's godot-states job already runs it and its --negative-control)

- **Every kind forgets what it reaches:** a crater, a merged mark, a scorch, a heap, a trench and a scar (each with its bank or rim) are laid on the line in one state stepped alone, 300 columns apart and away from the fighters. The 200 columns round each, read through the memos just before and again just after, must be the ground read whole, and so must the building grounds the memo holds. This runs on planet 12 (32-unit columns) and planet 7 (8-unit columns).
- **The lone row, walls on:** field planet 7, touch 1 (buildings across the line), heaps laid by each fighter in turn every 0.75 s. A state stepped alone must give, on every tick, the hash of the same state with its memos laid whole before every tick (what two states in turn or a rollback do).
  - That's the reliable reference. Twins stepped in lockstep share the memo's key, so with the heap laid before the step they read the same stale ground: a lone-against-twin row passed without the fix.
- **The negative control** (the existing `--negative-control` run): with `reachBlind` the kinds rows and the lone row must fail.

## Gates

All passed. The record is `docs/sim/runs/f6c64938/field-store-reach/gates.txt`, with the trace, the fix and the check edits under `scripts/`.

- **The rows catch it:** without the fix, the merged mark, the heap and the scar fail on both planets (9, 10 and 6 columns differ), and so does the lone row (apart from tick 65). The crater and the scorch were right before. The trench row passes with or without the fix on both planets: its bank stayed inside the old pad of two columns, so that part of the fix brings its reach in line with the store's rather than fixing a failure seen.
- **With the fix:** every row is 0 in main's data and in Orb's state. The negative control (`reachBlind`) is seen by the kinds rows (up to 16 differ) and the lone row.
- **Netcode's repro** (`rollback_check --setup=walls`, CI's settings: two seeds, 900 ticks, LAN and p120, with Netcode's walls-trial and wall-contact parks) passes, and its negative control catches 8 of 8. Alone, RIVAL now stands where both peers do.
- **Every gameplay hash is main's:** the hash trace is 300 of 300 in main's data and in Orb's state. Parity is 90 ok with the golden check passed on 5e86c6b3, and again on e6978a402.
- **Rollback and desync:** trial, Pile-On (both states), AI and the desync check pass.
- **CI's jobs:** godot-states (two_states, lerp, cross, field_static with both negative controls), godot-parity, godot-sim, xproc and its control, heap_records_check, juggle_check, walls_check, meet_check, and every Orb's-state job (b to f, Pile-On parts a, b and c) all pass.
- **The data and sim jobs:** 46 of 46 on f6c64938 with the patch.

## For Netcode

The walls-trial and wall-contact parks can go back in once this lands. Their `--setup=walls` run passed here on the fix. A twin stepped in turn shows this fault or hides it depending on when in the step the record is laid. In your probe the sim lays the heap inside the step, and the twin read the ground whole. In these rows the check lays it before the step, and the two twins shared the memo's key and read the same stale ground. So the reference here is a lone state with its memos laid whole every tick.
