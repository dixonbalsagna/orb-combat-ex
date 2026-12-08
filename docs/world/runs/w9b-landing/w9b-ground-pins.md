# Park: ground_check re-pin for window 9b (World, 2026-12-07)

`w9b-ground-pins.patch`, sha1 `b8ad515a8b01`, one file: `sim/world/tools/ground_check.gd`. Check only: no sim code or data. It goes after the 14 parks of `docs/sim/runs/fdc0ed4dc/window9b/README.md`.

**Why the hashes move.** Each is the state of an AI match after 120 to 180 ticks. Game Design's wear (`data/fight/wounds.json` `wearPerDamage` 260 to 250) changes damage from the first blows, so the fighters' state differs by then. The ground is not involved.

**Five move, not six.** The four gen 1 planet matches and the hand-made world move; the turn row (`n=1 63f6e5997f649eb8`) stands.

| Row | Window 8 pin | Window 9b pin |
| :--- | :--- | :--- |
| planet7/2400 | `cd806b9b067bd22d` | `ece59c1b9d578f3c` |
| planet3/1200 | `91d4d0a02dafd92b` | `ac3a20a02ffc972f` |
| planet25/4800 | `39c26d56f29139cf` | `fd3c19564d1ac04b` |
| planet11/2400 | `d5426aed49d89491` | `9bed9aed90218721` |
| handmade | `5e60bab5be9341dc` | `8f4a4ab5a4401e81` |

## Measured on the window tree (f27e3e6eb + parks 1 to 14)

- With the old pins, `ground_check` fails 2 rows.
- With the old pins and only `wearPerDamage` put back to 260, it passes, 0 failed. So the wear alone moves them.
- With this patch: `ground_check` exits 0, and all 112 world checks give a verdict line, 112 passing.
- Golden: unmoved, `0db715f4`. Parity passes against it (89 rows, 0 FAIL).

Records: `docs/world/runs/w9b-ground-pins/`.
