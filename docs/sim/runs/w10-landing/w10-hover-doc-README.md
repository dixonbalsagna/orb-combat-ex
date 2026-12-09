# The hovering start's event field, in the fx-events doc (window 10)

Simulation's counter-patch to World's grant `w10-hover-sim-grant.patch` (e1710663; `docs/world/pending/w10-opening-middle/`). Doc only: no code, no golden.

## Why

The grant gives `entrance_land` a `mode` field (`"air"` for the fighter who starts hovering). It isn't in `FX_FIELDS` (`sim/core/hash.gd`), so the light digest never reads it. That is right: it's a view field, as `owner` and the launch's `tier` already are. Hashing it would move every played intro's digest for a value the digest already sees through `y` and `r` 0.

But `docs/architecture/fx-events.md` says each type sets exactly the fields in its row. So the row has to say the field is there and outside the hash.

## The change

`w10-hover-doc.patch` (sha1 07767108d36208479cdbc065ff430c21d1528c94), `docs/architecture/fx-events.md`:

- **`entrance_fall`:** `y` is the ground, or for the fighter who starts hovering, their height in the air.
- **`entrance_land`:** it also carries `mode`. `"air"` means the fighter stops in the air at `y`, level with the other, and digs nothing (`r` 0). It is empty for a landing on the ground. It is a view field outside the hash, for Animation and VFX.

It applies to main 86d0af0cb on its own and lands with World's hover patches.
