# sea-cost (World, 2026-12-19): the cold start back to today's

The EP's note on `sea-buildings`: match start was 1 to 1.7 s slower. **Apply fourth**, after `flat-buildings`, `sea-buildings` and `city-landmarks`. Applies on 0555a03d2 with those three.

    git -c core.autocrlf=false apply docs/world/pending/flat-buildings/flat-buildings.patch
    git -c core.autocrlf=false apply docs/world/pending/sea-buildings/sea-buildings.patch
    git -c core.autocrlf=false apply docs/world/pending/city-landmarks/city-landmarks.patch
    git -c core.autocrlf=false apply docs/world/pending/sea-cost/sea-cost.patch

## Where the time went

The new sea test read the fine ground at every spot near a coast (about 5,300 reads a match, 0.3 ms each the first time).

## Fix

The test reads the **bake with the records** only, which is the ground a far building stands on and its pad is made from. `PLACES_REV` 8 to 9.

## Match start, medium planet, field cache off, seeds 7, 11, 23

Read on a **busy PC** (CPU about 62%, 16 Godot processes of other sessions), two alternating rounds.

| | today's main | the four parks |
|---|---|---|
| round 1 | 6.5 / 7.1 / 7.8 s | 7.2 / 7.4 / 7.4 s |
| round 2 | 6.7 / 7.3 / 8.2 s | 6.3 / 6.5 / 7.9 s |

Mean 7.26 s today, 7.12 s with the parks.

## What it gives up

On the fine ground (what is drawn near the line), 4, 6 and 14 buildings of about 3,200 have their centre or a corner below the sea; with the fine read it was 2, 4 and 10. Today it's 220, 73 and 196.

## Checked

- `sea_buildings_check`: a new third row (fine ground, centre and four corners: under 1 in 150). 0 failed; `--negative-control` 9 rows fail.
- Through `gate.mjs --verdict`: that, `city_landmarks_check`, `overlap_check`, `flat_buildings_check`, `field_lot_check`, `field_plan_check`, `density_check`, `lake_places_check`, `lake_shore_check`, `campaign_check`: 0 failed.
- The data job's 41 steps with all four patches: 0 failed. 0 CRLF.
- `parity.gd`: the same **5 of 90 rows** move. One regeneration covers all four.
