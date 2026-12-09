# frame_check's both-ways row keeps two standing fighters (window 10)

Simulation's check pin for World's hovering start (`docs/world/pending/w10-opening-middle/`, `w10-hover.patch` 1598a335 and its grants). It lands with the hover. Without it, CI's sim/core job goes red. Check only: no game code, no golden.

## The failure

On main 86d0af0cb plus the hover, `frame_check` fails 5 checks (6 FAIL lines), all in `_bothWays`, Camera's case.

`_bothWays` opens planet 7, touch 1 with no entrance. The grant's no-entrance branch now puts one of the pair in the air there. The row is written for two fighters standing on the same ground:

- **"Standing, he stays on his floor":** fails by 173.29 units on the +40 swing and 350.38 on the -40 swing, because the hovering fighter isn't on a floor.
- **"The same ticks each way":** fails with 105, 55, 105, 55. With one fighter in the air, the swing pivots on the standing fighter and slows by the airborne limit (`SimSwing._pivot`, `_limit`). Which way the ground under the hovering fighter moves then decides the time.

This is the law working as written on a new stage, not a fault. Main plus shallow-band, without the hover, passes the row unpinned: 258 ticks each way.

## The pin

`w10-core-pins.patch` (sha1 4e6080b809a6d5c66b2a2e57cc5a9dfa4a18c431), `sim/core/tools/frame_check.gd`:

- New `_noHover(row)`: it sets `openingHoverDy` to 0 for the row, then restores it, or erases the key if it wasn't there.
- `_bothWays` runs as `_noHover(_bothWays)`. The opening stays as it is on main (the band). Only the hover is off.
- No planet is forgotten, because `WorldPlanetWorld.openingHover` reads the data live and nothing else reads the key.

## Proof

| Tree | frame_check | Negative control |
| :-- | :-- | :-- |
| Main + hover (three patches), unpinned | 204 checks, 5 failed | |
| Main + hover + this pin | 204 checks, 0 failed; 258 ticks each way | 6 of 6 breaks caught |
| Main + shallow-band (no hover), unpinned | passes; 258 ticks each way | |

It applies to main 86d0af0cb on its own and to the hover tree. Records: `docs/sim/runs/86d0af0cb/window10-hover/`.
