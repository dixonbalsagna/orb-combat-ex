# ground-buildings (World, 2026-12-19): no building on ice or a peak

The EP's yes to the planet toy's rule. **Apply fifth**, after the four stage 1 parks. It can join a later batch. Applies on ea55827da with those four.

    git -c core.autocrlf=false apply docs/world/pending/ground-buildings/ground-buildings.patch

## Change

A building whose own point is on **mountains, ice sheet or sea ice** (the fine biome, by the bake's read) isn't laid. A town's centre never was (`sites.gd`); its edges could be. Refused before the people are shared out, so none are lost. `PLACES_REV` 9 to 10. Switch for tests only.

On three medium planets it removes **0, 22 and 25 buildings** of about 3,200. By the close-up (fine) read, 0, 3 and 1 still stand on a mountain border: the fine read costs what park 4 removed.

## Checked

- `sim/world/tools/ground_buildings_check.gd` (new, in `tools/world-checks.json`): 0 failed. `--negative-control` (run with `--fresh`): 2 rows fail (22 and 25 buildings).
- Through `gate.mjs --verdict`: that, `sea_buildings_check`, `city_landmarks_check`, `overlap_check`, `flat_buildings_check`, `field_lot_check`, `field_plan_check`, `density_check`, `lake_places_check`, `lake_shore_check`, `campaign_check`: 0 failed.
- The data job's 41 steps with all five patches: 0 failed. 0 CRLF.
- `parity.gd`: the same **5 of 90 rows** as the four parks move. Landing later it needs its own look at the golden.
