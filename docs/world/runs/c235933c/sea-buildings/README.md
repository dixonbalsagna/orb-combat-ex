# sea-buildings (World, 2026-12-19): Orb's 7

[playtest-1219.md](../../playtest-1219.md). **Apply `flat-buildings` first** (both edit `planet_world.gd` and `plan.gd`). Made on 31fc69efc.

    git -c core.autocrlf=false apply docs/world/pending/flat-buildings/flat-buildings.patch
    git -c core.autocrlf=false apply docs/world/pending/sea-buildings/sea-buildings.patch

## Cause

Three things let a building stand in the sea:
- a **street building** was judged along the fight's line only, not at its own spot up to 2,200 units to the side;
- a **far building** was let up to half a fighter's height under the sea;
- a **lot** (the pad a block stands on) is a tilted flat, and could dip under the sea at one end though every building it was fitted to was dry.

## Fix

- Every building is judged at its own planet point against sea level, by the lower of the two ground readings, and by its corners near a coast. A street building the sea takes is refused inside the plan, before the people are shared out, so **no people are lost**.
- A lot is raised by what its lowest footprint lacks.
- `PLACES_REV` 6 to 7: the cached far towns are laid again.

**A coastal town loses buildings:** a medium planet stands about **8% fewer** (3,314 to 3,035 on seed 7, park 1 applied).

## Checked

- `sim/world/tools/sea_buildings_check.gd` (new, in `tools/world-checks.json`): 0 failed on three medium planets, street and far buildings counted apart. `--negative-control` (as before): 6 rows fail (19 to 115 buildings in the water a row).
- `overlap_check` (people and landmarks unchanged), `flat_buildings_check`, `field_lot_check`, `field_plan_check`, `density_check`, `lake_places_check`, `lake_shore_check`: 0 failed.
- The data job's 41 steps on a shallow copy with both patches: 0 failed. 0 CRLF.
- `parity.gd`: **5 of 90 rows move**, the same five as `flat-buildings`: tick-0 state, the intro phase, composed intros, the swap match and the planet world. Regenerate once for both.
- **Match start:** a cold start on a medium planet takes 9.9 to 12.4 s against 8.7 to 9.6 before (field cache off): each ground read walks every record. Measured on a busy PC.
- `gate.mjs --verdict` on the new check and `overlap_check`: pass.

## Not fixed here

**Roads running into water** is the picture's: street paint covers a district's whole stretch, coast and all (Rendering).
