# A building keeps its own pad (World, 2026-11-30; window 3)

Pads (lots) are trimmed only against their own row's neighbours, so another row's or town's bank could reach into a standing building's footprint and raise one side of it. This was true before no-overlap; no-overlap moved where it showed ([ground-sit.txt](../../runs/no-overlap/ground-sit.txt)).

**It moves the golden**, so it needs a window. It applies on top of no-overlap (window 2).

```
git -c core.autocrlf=false apply docs/world/pending/pad-trim/pad-trim.diff
```

| File | Change |
| :--- | :--- |
| `sim/world/field.gd` | in `applyRecords`: where more than one lot reaches a point, a flat outranks a bank. One lot alone reads as before, to the bit; two flats on one spot still share it evenly. A test-only switch, `lotTrimOff` |
| `sim/world/tools/field_lot_check.gd` | a row: inside a lot's flat that another lot's bank reaches, the ground is the flat's own height. `--negative-control` turns the trim off |

## Before and after (planet 7, touch 3; before = window 2)

"Daylight": the ground is under a building's base by more than the plinth reaches (320). "Over": the ground at some point of the footprint is above the base.

| | Medium | Small | Big |
| :--- | :--- | :--- | :--- |
| Daylight, all buildings | 1 → 1 | 0 → 0 | 4 → 4 |
| Over by 75+, all | 103 → **85** | 28 → 22 | 105 → 104 |
| Over by 150+, all | 33 → **30** | 11 → 10 | 19 → 19 |
| Most over, all | 364 → 323 | 218 → 218 | 433 → 433 |
| Over by 75+, lane buildings | 20 → **9** | 4 → 2 | 1 → 1 |
| Over by 150+, lane buildings | 6 → **3** | 0 → 0 | 0 → 0 |
| Newly over by 150+ (was within 75) | 0 | 0 | 0 |
| Mended (150+ to within 75) | 3 | 1 | 0 |
| Building bases that move | 24, most 44 | 14, most 31 | 21, most 29 |
| Fight line columns that differ | 5 of 4,800, most 3 | 6 of 2,560, most 6 | 0 |
| Steepest steps on the line | unchanged | unchanged | unchanged |

Of the three Medium buildings named in the ground report: **B87** 271 → 36, **B91** 364 → 62, **B123 stays at 158**. B123's far corner is under no pad at all (its lot box does not reach it), which is a different flaw and is not fixed here.

## Golden

On window 2's tree the golden passes without this park. With it two rows move: `matches` (three replays: swap seed 1 from tick 2880, mirror-villain seed 1 from 10200, mirror-villain-flip seed 2 from 16080) and `planet worlds (golden)` (the seed-4 planet match, from tick 360). Tick-0 state does not move. Simulation re-records; no recipe needs to change.

## Checks

| Run | Result |
| :--- | :--- |
| `field_lot_check` | passes: 79 of 79 such points on the flat's height (worst 0.7) |
| `field_lot_check -- --negative-control` | the new row fails: 73 of 79 (worst 60.3) |
| every world check (106) | 105 pass. `overlap_check` failed one row in a shard's shared data folder and passes fresh: that is the kept-town fault in [town-cache-key](../town-cache-key/README.md), present without this park too |

**Re-proven on main after window 2** (2b52e5a4, 2026-12-01): the check passes and its negative control fails as above; the golden moves the same two rows from the same ticks (the three `matches` replays and the seed-4 planet match). The park applies unchanged.

Records: [runs/pad-trim](../../runs/pad-trim/).

## Not covered

Planet 7 only. The ground is read at nine points a building from the sim, not from Rendering's coarser tiles. No stills: the change is a few buildings' ground, so a look gate would use B87 and B91, where the rise sits behind the buildings and barely shows.


Note (EP, at landing): the golden moves list here is superseded by Simulation's certified list in docs/sim/runs/5efdcff3/window3-target/README.md (five entries: swap s1, mirror-villain s1, mirror-villain-flip s2, mirror-hero-flip s2 in its light digest only, and the seed-4 planet match).
