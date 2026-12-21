# flat-buildings (World, 2026-12-19): Orb's 16 and 18

[playtest-1219.md](../../playtest-1219.md). Made on 31fc69efc.

    git -c core.autocrlf=false apply docs/world/pending/flat-buildings/flat-buildings.patch

## Cause and fix

A planet's buildings sit on a flat map measured from the match's first line, where a width along the line covers `cos(z / R)` of the ground it says. Far places were squeezed: of about 3,400 buildings a planet, 200 to 525 under half width, the narrowest 16 units.

- A building where the map narrows by more than 1% gets the **map width** `w / cos(z / R)` (held at 10 times), so its true width is what was drawn up. The picture and the sim both work from that map, so neither changes. The streets' own rows are under 1% and stay bit for bit.
- Claims are made with the map widths, and the claim grid lists each claim in every cell it covers; a far town's plain buildings now claim their ground one by one (they were never checked against each other). **A planet has 1.5 to 2% fewer far buildings**: the ones that would have stood in a neighbour.
- **A beam now reaches no farther to the side than the lanes** (46 body heights). It ignored depth, so it damaged any building at its place along the line, however far off; wider map widths would have made that worse.

## Checked

- `sim/world/tools/flat_buildings_check.gd` (new, in `tools/world-checks.json`), through `gate.mjs --verdict`: 0 failed on three medium planets: no building under 85 or over 850 true width, none standing in its neighbour, a beam reaches a street building and leaves one kilometres aside. `--negative-control` (laid as before): the width row fails on all three (258 to 317 slivers).
- `overlap_check`, `density_check`, `campaign_check`: 0 failed.
- The data job's 41 steps on a shallow copy with the patch: 0 failed. `git apply --check` clean; 0 CRLF.
- **`parity.gd`: 5 of 90 rows move**, as expected: tick-0 state, the intro phase, composed intros, the swap match and the planet world. **The golden needs regenerating with this** (Simulation's file; I haven't included it).

## To know

- **Rendering:** a far building's window pattern is laid by its map width, so its windows are as narrow as before while the building is its true width. A small thing to divide out if it shows.
- **`heap-records` (pending) needs one line after this:** a heap's radius is taken from `b.w`; for a far building that is now the map width. I'll change it once this lands.
