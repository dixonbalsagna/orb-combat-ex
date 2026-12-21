# city-landmarks (World, 2026-12-19): Orb's 4, the repeated skyscrapers

[playtest-1219.md](../../playtest-1219.md). **Apply third**, after `flat-buildings` and `sea-buildings`. Applies on 54506227e with those two.

    git -c core.autocrlf=false apply docs/world/pending/flat-buildings/flat-buildings.patch
    git -c core.autocrlf=false apply docs/world/pending/sea-buildings/sea-buildings.patch
    git -c core.autocrlf=false apply docs/world/pending/city-landmarks/city-landmarks.patch

## Cause

A city's plan is five copies of the street laid side by side (a town's is three), and every copy had its own landmarks. So a city stood four or five Crown Towers, clock towers, ledger halls and chimney stacks.

## Fix

Each place keeps **one set**: of each landmark, the copy nearest the middle of the plan that actually stands. The others stand as the ordinary building they were before they became the landmark, on the same spot. A middle copy lost to the sea or to taken ground leaves the landmark to the next one out. `PLACES_REV` 7 to 8.

On seeds 7, 11 and 23 (medium): **218, 232 and 213 landmarks become 83, 82 and 84**. 2 of 149 places end with one landmark kind fewer than before (seed 7 place 10, the Crown Tower; seed 23 place 48, the village hall): the only copy kept is refused later, when the far towns claim their ground.

## Not done here

**All cities are still one layout** (the same districts and the same four landmarks, turned and seeded differently). Variety from city to city is generator work: see [gen-today.md](../../gen-today.md).

## Checked

- `sim/world/tools/city_landmarks_check.gd` (new, in `tools/world-checks.json`): 0 failed. `--negative-control` (every copy kept): 3 rows fail (128 to 150 landmarks over).
- Through `gate.mjs --verdict`: that check, `overlap_check`, `sea_buildings_check`, `flat_buildings_check`, `field_lot_check`, `field_plan_check`, `density_check`, `lake_places_check`, `lake_shore_check`, `campaign_check`: 0 failed.
- The data job's 41 steps on a copy with all three patches: 0 failed. 0 CRLF.
- `parity.gd`: **5 of 90 rows move**, the same five as the other two. One regeneration covers all three.
