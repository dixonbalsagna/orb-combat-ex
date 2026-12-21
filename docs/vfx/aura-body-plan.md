# Auras with a body: the high-tier look and its low-tier twin (VFX, paper, 2026-12-21)

For the EP, on ADR 0016 (Compatibility is the Low tier; Forward+ may be the High tier) and the stand-in's `docs/ep/proposals/going-native-what-orb-would-want.md` item 4 and its seven rules. Paper only: nothing is built, nothing in the repo tree changed. Orb's own words, from the toy: "extremely satisfied with this two-layer aura", and "rocks levitating around a powered-up individual look cool".

## What is already there (it is the Low tier, and is kept)

| Part | Where | Today |
| :--- | :--- | :--- |
| The aura | `render/vfx/look/energy_view.gd`, `shaders/energy.gdshader` | One rectangle a fighter behind the body, a shader over Animation's ten capsules: up to 5 layers, a saved `{pattern, colour}` choice (`aura-choice.md`), on when charging, attacking or in a struggle |
| Lifted rocks | `rocks.gd` | 5 pieces at tier 3, 10 at tier 4 (cap 12), quads of the ground's own earth, uneven, drifting slowly, rise in 0.8 s, let go in world space |
| Cracks under the fighter | `react.gd`, `crack_gen.gd`, `crack_mesh.gd` | Standing cracks on the ground, kept sets, hairlines thinned at Low |
| Dust | `earth.gd`, `debris.gd` | Low puffs in the biome's colours, one pool of 460 for all debris |
| Water | `water.gd` | Splashes, rings, wake. The "dished circle" of `power-language.md` idea 8 is **not built** |

## The one rule that makes a saved aura read the same on both tiers

Split every part into **identity** and **richness**.

- **Identity** is what makes the aura *this* aura: the layer list, the pattern's flow and shape, the colour set (after the partner swap), the reach (within one body height of the body), the band count and band edges, the crack pattern (same seed, same main cracks), and the arrangement rule for rocks (uneven distances and heights, never a ring). **Both tiers compute these from the same data and the same code, and they come out equal.** The tier is never in the saved choice, never sent, never in a hash.
- **Richness** is what the high tier adds on top: more pieces, real light on the world, a crisp contact line where the aura meets the ground, a glowing crack core, a lit dust. Richness **only adds**: it never removes, recolours or reshapes an identity part. The high picture is the low picture with more in it.

**A check, written before the build:** (1) an `effects_check` row compiles the same choice for both tiers and asserts the identity list is equal (layers, colours, reach, crack seed, rock arrangement for a given seed and count); (2) once Tools has a native capture, a pair of stills of the same fighter, same seed, same choice, one per tier: the aura's silhouette mask on the two agrees (target: overlap of at least 0.9) and its three main colours differ by less than a set hue step. The look gate then shows three pictures: reference, high, low (the stand-in's push 3).

**Nothing the player needs is in one tier only.** Every new piece sits behind the fighters' plane, none hides a fighter's capsule box, none is brighter than the fighter's own aura at its peak. Two players online on different tiers see different richness and the same match.

## Part by part

### 1. A volume to look into

- **High:** the aura drawn as **three depth shells** behind the body (a far one, faint and wide; a middle one; an inner one hugging the capsules), each a banded hard-edged layer of the same shader, with a small parallax between shells as the camera and the fighter move, so it reads as a thing with depth you see into. Where a shell meets the ground (and a lifted rock) a **one-band contact line** in the aura's colour: a depth read, crisp, not a soft glow. The inner shell's pattern flows faster than the outer, so the eye reads depth from the difference.
- **Low twin:** the two-layer aura as it is (outer and inner in one rectangle), the same silhouette and bands, no parallax, no contact line.
- **Cost, first:** the three shells are the same program drawn three times on a body-sized area: small. The contact line needs the depth texture, so one extra read of it per aura; to measure (Performance's frame-bench on Orb's PC; an integrated-graphics reading only if Orb allows it, the stand-in's push 4). Brightness: the shells hold the shader's existing caps (light compressed and capped, red share held, darkness short of black, lightning redrawn at most twice a second), so the volume adds area, not peak.

### 2. Lifted rocks and dust

- **High:** many more pieces, **as small lit meshes** rather than quads (chunky slabs and wedges, five to nine faces, one instanced draw): about 24 at tier 3 and 48 at tier 4 a fighter, same arrangement rule, same slow drift. Each lifted rock leaves a **dished hole in the ground** where it came from (a decal on the ground, in the crack set), so rock and hole match; when the fighter stands down the rock is let go in world space as now, falls into its hole and kicks one low puff. **Dust:** a low sheet of puffs lifts off the ground round the feet, and each puff is **tinted in two bands by the aura's light** (the side facing the fighter takes the colour, the far side stays the ground's own dust). Rock faces take the same two-band light.
- **Low twin:** 5 and 10 quads as today, in the ground's earth; the dust puffs get one flat tint of the aura's colour (a per-puff choice from the same colour set, so the colour still reads); no hole decal.
- **Same read:** the count differs, the arrangement and colour do not. Rocks stay behind the body plane and inside the reach.
- **Cost:** the pool is 460 for everything and debris spawns are budgeted (260 and 200 a tick); meshes go in their own instanced draw (one more call a fighter), so a 48-piece cloud is a second budget, not part of the 460. Not measured; first reading is a two-aura scene.

### 3. The ground cracking and glowing

- **High:** the standing cracks the fighter already makes get a **glowing core** in the aura's colour, two bands (a bright core line and a darker edge), brighter with the power tier and lit **onto the underside of nearby rocks and dust** as a faint rim. The glow rises over at least 6 ticks as the power does and stays steady (no pulse faster than one beat in 2 seconds, none at all under reduced motion). At tier 4 the deepest cracks may run a little longer; the pattern is the same one the low tier draws.
- **Low twin:** the same cracks, same pattern, the core line drawn as a **flat tint** of the aura's colour, no light on anything.
- **Cost, first (this is the new brightness):** the core line's colour is capped at the aura rim's own peak (no whiter than it), its area is a thin strip, and the **flash register must count it at its own size** (the register's pixel weights; RL-318). Gate: the analyser at 2.5 in both modes on a scripted tier 1 to 4 power-up, day and night. Not built until Tools' native capture can read the high tier.

### 4. Water pushed back

- **High:** over the sea a powered-up fighter holds a **dished bowl in the surface** (the waterline dips under them, a raised rim of foam round it, two thin rings running out and slowly widening, spray lifted off the rim at the top tier). The bowl's depth and width follow the tier (a body height at first, up to four at the top, `power-up-ideas.md` idea 3). It needs the sea's top edge as a strip I can displace; to ask Rendering whether it is.
- **Low twin:** the same bowl **as a notch cut in the waterline strip** with the foam rim and the two rings as flat quads, no displaced mesh, no spray.
- **Same read:** same bowl radius and rim; only the finish differs. The water's gameplay is unchanged (drawing never feeds the sim).

## Rules from the stand-in's list, and where they land

| Rule | Here |
| :--- | :--- |
| One look at two strengths | The low twin is stated per part above and is the game as it plays |
| Cel-shaded and crisp; none of the rejected list | Every new thing is banded and hard-edged. No haze, no blur, no fade-in dissolves (pieces rise and fall, they do not dissolve), nothing over a fighter. No volumetric fog: it is soft by nature |
| Nothing the player needs in one tier only | Pieces behind the body plane, none in front; a hidden-fighter rule is untouched |
| The saved aura is the same aura | The identity list and its check, above |
| Drawing never feeds the sim | All of it is drawn from the fighters' state and the match seed; no `S.rng`, no hash |
| Brightness goes through the safety checks in both modes, costed first | Parts 1 and 3 name their caps; parts 2 and 4 add no peak |

**Legal's old caps on powering up (RL-239 and RL-240: a few pebbles at uneven heights, no ring of rocks, no wind lines, a thin slow ring) were look rules.** Since Orb's ruling of 7 November (RL-258) look rules are Orb's creative direction and never block a gate. I keep them as the **defaults** (uneven, no ring, no wind lines, the beat no faster than one in 2 s) and ask only whether Orb wants the cloud as large as 48 pieces; that is a look question for Orb, not a gate.

## Order of work

0. **Tools' native capture** (so a high-tier picture and its flash reading exist). Nothing below can pass the look gate without it.
1. The low-tier twins that are not what exists today: the per-puff tint on dust and the flat crack tint (small, both tiers, one park, flash both modes).
2. High, slice A: the shells and the contact line. Slice B: lit rocks, holes and two-band dust. Slice C: the crack glow (the flash read is the long step). Slice D: the water bowl (waits on Rendering's answer about the sea's edge).
3. Each slice is one park: patch, `effects_check` rows (the identity equality row first), a three-picture side-by-side, a flash run in both modes, a number from Performance.

## Needs from others

Tools: the native capture path and a flash reading from it. Rendering: depth texture on the high tier, the sea's top edge, one aura light a fighter if I use real light on the ground (a banded light, no shadows). Performance: two-aura scene reading. Orb: the size of the rock cloud, and whether the glow stays tied to tiers 3 and 4.
