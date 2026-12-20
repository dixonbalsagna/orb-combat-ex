# Ask to Simulation: the taunt field, D-pad Up, and dropping `escape` from the input record

Controls, 2026-12-19, through the EP. **No word gets wider**, so the transport, the replay format and prediction keep their shape.

## The layout asked for

| Field on `SimIntent` | Values | Edge or level | Where it packs |
| :--- | :--- | :--- | :--- |
| `taunt: int` (Encounter's proposal, agreed) | 0 none, 1 Left, 2 Right, 3 Down | edge | first word, bits 20 to 22 (`special`'s field): `special` 4, 5, 6 mean taunt 1, 2, 3. `pack` writes `3 + taunt` when `special` is 0; `unpack` gives `taunt` and leaves `special` 0 |
| `partnerRing: int` (name to agree; waits for GD's re-ruling of section 9) | 0 none, 1 tap, 2 hold | edge | second word, bits 27 to 29: `targetCmd` values 6 and 7, the two spare ones. Right stick on only, as the whole second word |
| `escape` | gone | | first word, bit 42 becomes spare and `unpack` refuses it set |

- A power special on the same tick as a taunt wins (specials are off today). A target command on the same tick as Up wins.
- Reads of `special` never see a taunt, so `DirBrawl`'s "any non-zero special" stays right.
- `net/session.gd`'s `EDGE_MASK` already clears the `special` bits on a predicted tick, and `targetCmd` is not a held field: no prediction change for these three.

## Simulation's lines

- `sim/core/hash.gd`: `INTENT` loses `"escape"` and gains `"taunt"` (and `"partnerRing"` when it is built). **This moves every state hash, so the golden is regenerated once**; landing the taunt field with the `escape` removal costs one regeneration, not two.
- `sim/core/tools/parity.gd`: the `escape` rows of the intent checks become `taunt` rows.
- `sim/core/intro.gd:545`, `sim/core/well.gd:224`: drop `i.escape` from the "any press" reads.
- `sim/core/tools/golden_recipes.gd` draws `special` from 1 to 7 at random. A record that goes through `pack` turns 4 to 6 into taunts. Simulation's call whether the fuzz keeps that range.

## Who else

Controls writes `intent.gd`, the layout and the hub. Encounter's four `escape` reads go in the same change, and Encounter reads `taunt`. The full list per owner comes with the Escape park.
