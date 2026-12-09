# w10-air-arrival-fx: an arrival in mid-air leaves no ground effects

For window 10, with World's hovering start (`docs/world/pending/w10-opening-middle/`, HOVER.md "For others").

`apply.patch` (sha1 `7112f32a`, two files in `render/vfx/`), made against main 86d0af0cb with World's three patches applied. It also applies on main alone, where it changes nothing, because nothing sends `mode "air"` there.

## What changes

- `vfx_hub.gd`: `entrance_land` with `mode "air"` does nothing. Before, the mid-air arrival threw the ground landing's dust, clods and ring (or a splash over deep water).
- `earth.gd` is unchanged: the gate sits in the hub, above both the ground and the water branch.
- `tools/effects_check.gd`: rows for an air arrival over land and over deep water, and for the ground arrival that follows it.

## What a player sees

- Hovering openings: the lower fighter stops in the air with nothing under the feet. The faint falling streak above the fighter stays.
- The other fighter's ground landing keeps its dust and ring. Its pieces fly in a slightly different arrangement than with World's patches alone (the default match throws 37 pieces instead of 34), because the mid-air dust no longer draws from the shared debris random stream first.
- Openings with no hover: unchanged, pixel for pixel.

## Not in this park

The fighter still plays the ground landing pose in mid-air. That is Animation's air arrival in HOVER.md.

Run record: `docs/vfx/runs/86d0af0c/w10-air-arrival-fx.txt`. Pictures (not committed): `docs/vfx/img/w10-air-arrival-fx/`.
