# beam-tower-pin: beam_segments_check's tall-tower row, re-pinned for batch 2 (Simulation, 2026-12-22)

`beam-tower-pin.patch` (sha1 84ffb37c; `sim/core/tools/beam_segments_check.gd` only, Simulation's; 0 CR bytes) lands **with batch 2**. Gates: `docs/sim/runs/26f2c1be7/beam-tower-pin/gates.txt`.

**The cause.** On main + batch 2, `beam_segments_check.gd --ci` failed one row: "a stream bent down through a tower damages it (0 hp)". The row takes the tallest tower on the fight's plane of seed 11's planet (`_site`), with a tie kept by list order.
- Main has two towers of 4,875. The first in the list is tower 26, 187.5 off the plane, and the stream bent down through it takes 1,894 hp.
- Batch 2's `city-landmarks.patch` reorders the buildings. The first 4,875 tower is now 270, 1,605 off the plane. That's still inside a blast's reach (`Z_REACH`), so `_site` keeps it, but it's outside the stream's carve (`damageArea`'s radius, about 430 at stage 5). The stream passes it by, and it loses 0.
- Bisected: main + flat-buildings passes, main + the first three World patches fails, and the debug line names the two towers.
- Nothing in the stream changed, only which tower the row reads.

**The pin.** `_site` takes an optional `maxDz`; the other rows don't pass it and are unchanged. The tall row asks for a tower within `TALL_DZ` (300) of the plane: on the stream's own line, as the row means.
- On main it takes the same tower as before. Every row's line is the same as main's (19 checks).
- On main + batch 2 it takes a 4,875 tower near the plane, which loses 2,162 hp to the bent stream and 0 held steady: passed (19 checks).
