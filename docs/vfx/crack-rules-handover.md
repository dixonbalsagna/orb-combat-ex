# Crack rules: what the ground's shader keeps from `crack_gen`, and what the toy's rules replace (VFX, 2026-12-18)

For Rendering's ground B plan (`docs/rendering/ground-b-plan.md`, G1, switch `GROUND_CRACKS`) and the stand-in's toy (`prototype/ground-toy/README.md`). `render/vfx/crack_gen.gd` builds today's strips on the CPU as polylines, from a crater or slide record; the toy's rules are written as numbers and drawn in the ground's pixels. While both exist they should not differ in what a blow does, so this is the line between the two.

## The switch

`VfxHub.ground_cracks` (grant patch in `docs/vfx/pending/ground-crack-gate/`): while it is true, `cracks_enabled` reads false for every reader, so no crack set is built, none is drawn, and the F6 key cannot bring them back. Off, today's strips are as they are. Rendering's G1 park sets it in one line: `host.vfx.ground_cracks = RenderLook.GROUND_CRACKS`. Nothing else of VFX's changes.

## Keep (the shader should carry these over unchanged)

| Rule in `crack_gen` | Why it stays |
|---|---|
| **The blow's seed**: `VfxCrackGen.crater_key(x, r, depth)` and `slide_key(x0, x1, hw)` (whole-number hashes of the record, stable however the record arrives: event, `S.craters`, a seek, a snapshot, a late join) | The toy asks for "a hash of the blow's seed and the line's number". Use these as the blow's seed, so a seek or a late join draws the same cracks, and the strips and the ground agree during the overlap. |
| **A blow under `CR_E_MIN` (0.5) leaves no cracks**, whatever the ground | The toy's own floor is per ground (a light blow never cracks soil, sand never cracks), which is stricter; keep 0.5 as the lowest floor under all of them. |
| **Slides** (`slide_lines`): two splits along the trench's edges in pieces, a herringbone of spurs every `SL_STEP` (40 x WS) at 0.35 to 0.8 rad, more and shorter on paving (0.85 / 0.8 against 0.55 / 1.0), and a fan of 2 to 8 cracks where it stopped | **The toy has no slide rule.** A knockback trench is half of what the ground gets in a Pile-On. Keep mine until the stand-in writes one for the toy. |
| **Quality scaling** of the count (`SPOKES_BY_QUALITY` 0.5 / 0.75 / 1.0) | Performance's ladder; the toy gives no count to scale. |

## Replace (the toy's rules win; drop these when `GROUND_CRACKS` ships)

| Rule in `crack_gen` | Replaced by |
|---|---|
| Spoke count `3 + 1.7 x root(E)`, cap 16, **the same for every ground** | By ground: rock 5 + 3 x root(E), ice 6 + 4 x root(E), pavement joints and tipped slabs, soil polygons (a strong blow only), sand none |
| **78% of spokes run along the ground's x axis, within 0.56 rad** (`CR_X_BIAS`, `CR_X_SPREAD`): a trick so a line reads from a grazing camera | The cracks are fixed to the ground and the camera is never an input. Some will run toward the camera after the view turns; the toy's Turn slider shows it, and Research asked Art and VFX whether that is acceptable. I accept it: the strips' x bias was the cause of the "vines". |
| `Z_CRACK_MAX` / `Z_CRACK_BACK` clipping (nothing in front of the fighters' line, nothing past the ground band) | The ground's pixels need no clip: there is no strip to stand above the ground. The held-ground rule in front of the line is the ground's own. |
| Width `0.006 x r` clamped 6 to 44; fissures `0.022 x r` clamped 24 to 300 | Toy: 3 + 2.6 x root(E) at the root (5.6 / 8.4 / 10.8), narrowing to 35% at the far end; a least width of 1 pixel widened in place |
| **Fissures** (1 + E/12, up to 3, along x at +/-0.30 rad, a dark throat with a lit lip, for E >= 6 or a special blow) | **Faults**: 0 / 1 / 3 by strength, 3 to 8 radii, walked along the grain of the land in 90-unit steps, kept after any number of later blows, and links (rifts) between nearby blows |
| The walk: heading pulled 28% back to the first each step, a fork with chance 0.30 to 0.34 at most once (depth 1) | Per ground: rock forks 0.35 / 0.6 / 0.85 by strength and again for the biggest; ice nearly straight with rings; the toy's jagged-step rule |
| `cause == "powerup"` cracks all round, an impact along the ground | Dropped: the toy's spokes are all round already. If a power-up should crack differently from an impact, that is a rule the toy has to say first. |
| The lit lip on a chosen side of a fissure | The lip is on the side the world's fixed sun lights, 40% of the crack's width, so it never swaps sides as the view turns |
| Growth: a set appears whole in a tick | Growth by the tip advancing (1.9 radii a second, each line 30% faster or slower), nothing fading in |

## The braced landing and the lunge's ends

`VfxDash.land_hook(x, ground_y, z, slot, kind)` (speed-pick park) is called when a lunge or zip ends on the ground. Nothing in the dash builds or reads a crack set, so nothing of it changes when the strips go. When G1 lands, Rendering binds the hook and lays its own small mark in its own store at that point (a mark kind for a rush's contact, a light blow's strength at most); the dash only gives the place. A take-off end has no hook yet; it is one line in `dash.gd` `_took_off` if the kick-off should crack the ground as well.
