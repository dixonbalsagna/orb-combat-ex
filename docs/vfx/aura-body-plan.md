# Auras with a body: the high-tier look and its low-tier twin (VFX, paper, 2026-12-21; revised the same day after the stand-in's review)

For the EP, on ADR 0016 (Compatibility is the Low tier; Forward+ may be the High tier) and the stand-in's `docs/ep/proposals/going-native-what-orb-would-want.md` item 4 and its seven rules; revised on `docs/ep/reviews/vfx-native-plans-review-2026-12-21.md`. Paper only: nothing is built. Orb's own words, from the toy: "extremely satisfied with this two-layer aura", and "rocks levitating around a powered-up individual look cool".

## What is already there (it is the Low tier, and is kept)

| Part | Where | Today |
| :--- | :--- | :--- |
| The aura | `render/vfx/look/energy_view.gd`, `shaders/energy.gdshader` | One rectangle a fighter behind the body, a shader over Animation's ten capsules: up to 5 layers, a saved `{pattern, colour}` choice (`aura-choice.md`), on when charging, attacking or in a struggle |
| Lifted rocks | `rocks.gd` | 5 pieces at tier 3, 10 at tier 4 (cap 12), quads of the ground's own earth, uneven, slow, rise in 0.8 s, let go in world space. They stand down while a fighter charges or transforms (the two-marks rule, below) |
| Cracks under the fighter | `react.gd`, `crack_gen.gd`, `crack_mesh.gd` | Standing cracks, kept sets, hairlines thinned at Low |
| Dust | `earth.gd`, `debris.gd` | Low puffs in the biome's colours, one pool of 460 for all debris |
| Water | `water.gd` | Splashes, rings, wake. The "dished circle" (`power-language.md` idea 8) is **not built** |

## The rule that makes a saved aura read the same on both tiers

Every part is split into **identity** and **richness**.

- **Identity** (computed equal on both tiers, from the same data and code): the layer list, the pattern's flow and shape, the colour set (after the partner swap), the reach (the Low tier's outer layer is the limit: no High shell is wider), the band count and band edges, the crack pattern (same seed, same main cracks), the **rocks' largest pieces and where they are** (below), and **what a piece may cover**: the area and opacity that rocks, dust and spray may cover is a number equal on both tiers, and **no piece on either tier covers any fighter's box, the owner's or the opponent's**, whatever lane or depth the opponent is in. The tier is never in the saved choice, never sent, never in a hash.
- **Richness** (the High tier only adds; it never removes, recolours or reshapes an identity part): more and smaller pieces, real light on the world, a crisp contact line, a glowing crack core, lit dust. The High picture is the Low picture with more in it.

**Checks, written before the build:** (1) an `effects_check` row compiles the same choice and seed for both tiers and asserts the identity list is equal, including the first 5 (tier 3) or 10 (tier 4) rocks' places and sizes; (2) a cover row: for a scripted pair with the opponent at the same, one lane deeper and one lane nearer, no piece's box meets either fighter's box, and the cover area is at most the cap, on both tiers; (3) once Tools' native capture exists, a pair of stills of the same fighter, seed and choice, one per tier: the aura's silhouette mask overlaps by at least 0.9 and the three main colours differ by less than a hue step. The look gate shows three pictures: reference, High, Low.

## The two-marks rule (k01) is Orb's call: both ways are planned

Animation's creative rule k01 (from Orb's 2026-10-01 acceptance): **at most two of the seven power-up marks at any moment.** The aura is one; the ground (rocks, cracks, lifted dust: one bundle) is one; a charge already counts two, which is why the rocks stand down in a charge today. A light pool on the ground and a contact line are not marks (`power-up-ideas.md`). One switch in data, `ground_in_charge`, holds the two plans, so one build gives Orb both pictures of the same top-tier power-up:

| | **A: the rule kept** (`ground_in_charge` off) | **B: the rule lifted for the power-up** (on) |
| :--- | :--- | :--- |
| In a charge | The aura's volume, its contact line with the ground and its light pool; the ground stays quiet (no rocks, no glowing cracks, no lifted dust) | The same, and the ground bundle rises as the charge climbs: rocks lift, cracks glow by tier, dust lifts |
| Standing, attacking, in a struggle | The aura and the ground bundle may share the moment (two marks); the aura lights the rocks, the dust and the crack rim | Same |
| Not charging, no aura | The ground bundle alone for a tier 3 or 4 fighter standing or hovering (as today) | Same |

Under A the High tier's richness in a charge is the volume, the contact line and the light pool; under B it is the whole cloud. Nothing in the rest of this page depends on which, except where it says so.

## Part by part

### 1. A volume to look into

- **High:** the aura drawn as **three shells** behind the body: a far, a middle and an inner one hugging the capsules, with a small parallax between shells as the camera or the fighter moves. **The far shell is a flat, hard-edged band**: a lower-contrast layer with a crisp edge, never a see-through falloff, and no wider than the Low tier's outer layer. The middle and inner shells are the shader's own bands; the inner pattern flows faster than the outer so the eye reads depth from the difference. Where the aura meets the ground (and a lifted rock, when there are any) a **one-band contact line** in the aura's colour: a depth read, crisp.
- **Low twin:** today's two-layer aura (outer and inner in one rectangle), same silhouette and bands, no parallax. **The contact line's twin does not need the depth texture** (Rendering, `forward-plus-plan.md` section 8: it is on High only, and Low cannot rely on it): a flat hard-edged strip of the same colour laid on the ground line under the aura, at the ground's height the sim already gives (`groundY`), and none on a lifted rock. On High the line is the shell's depth against the scene's, so it also follows rocks and buildings the strip cannot.
- **Cost, first:** three shells are one program drawn three times on a body-sized area; the contact line needs one depth read an aura (`hint_depth_texture`, read by a transparent pass after the opaque ones; the curved planet is already in it). To measure (Performance's frame-bench on Orb's PC). Brightness: the shells keep the shader's caps (light compressed and capped, red share held, darkness short of black, lightning redrawn at most twice a second), so the volume adds area, not peak.

### 2. Lifted rocks and dust

- **The cloud.** First picture at **24 rocks at tier 3 and 48 at tier 4** a fighter. **The Low tier's 5 and 10 are the High tier's biggest rocks, in the same places and sizes** (the arrangement is drawn from one seeded stream: the first 5 or 10 are the large rocks; the High tier then adds from the same stream). **Chunky, not confetti:** a size spread of about 1 : 0.5 : 0.25. At 48: 10 large (the Low tier's), 14 medium at half their size and 24 small at a quarter. At 24: 5, 7 and 12. Ratios are data, read against a picture. Nothing in the cloud is a ring, and nothing is evenly spaced.
- **High:** the rocks are small lit meshes (five to nine faces, one instanced draw). Each lifted large rock leaves a **dished hole** where it came from (a decal in the crack set), so rock and hole match; at stand-down a rock is let go in world space as now, falls into its hole and kicks one low puff. **Dust:** a low sheet of puffs lifts off the ground round the feet, **never higher than a set share of a body height** (first guess 0.3, read against Animation's shin height; the same number on both tiers: it is identity), so the feet's contact with the ground always reads, which is how a player tells standing from hovering. Each puff is tinted in two bands by the aura (the side facing the fighter takes the colour).
- **Low twin:** 5 and 10 quads as today, same places and sizes; dust puffs take one flat tint of the aura colour per puff; no hole decal.
- **A cap for the pane, and who keeps rocks.** A pane draws at most **96 rocks** (two fighters at full power; data). Kept in this order, so nothing pops when it is hit: (1) the large rocks of every fighter in the pane, always (at most 10 each; the Low tier draws only these); (2) the medium, then the small, shared round-robin between the fighters by **power tier, highest first, then seat**, one piece each in turn until the cap. Distance to the camera never decides, so a fighter drifting out of frame loses nothing. A piece the cap frees or takes eases in or out over 0.8 s by rising from, or settling into, its own hole (the rise and let-go rule above), not by fading. The Low tier's worst case is four seats at 12 each, 48 quads.
- **Cover** (identity): the cap on the area the cloud covers is one number for both tiers, and no rock meets a fighter's box (checked row 2 above). A rock is placed in the ground and the air round its owner; if its place would meet the other fighter's box it **is not placed there** (a spawn rule: the arrangement leaves that sector empty for that frame's placement), it is not drawn and then hidden.
- **Cost:** meshes get their own instanced draw (not the 460 pool). Not measured; the first reading is a two-aura scene.

### 3. The ground cracking and glowing

- **Tied to tiers 3 and 4, and the colour is the player's:** **none at tiers 1 and 2** (the cracks, no glow); **a thin glow at tier 3** (a core line a third of the full width, at lower brightness); **the full two-band core at tier 4** (a bright core line and a darker edge). The colour is the fighter's **saved aura colour** (the colour set's first colour, after the partner swap; the fighter's own glow colour for `{}`), for every fighter, made or preset. The glow lights the underside of nearby rocks and the dust as a faint rim (High).
- **Low twin:** the same cracks, the same pattern, the same three steps, drawn as a **flat tint** of that colour (thin at 3, full at 4), no light on anything.
- **Rise and steadiness:** the glow rises over at least 6 ticks as the power does and holds steady: no pulse faster than one beat in 2 seconds, none under reduced motion. It belongs to the ground bundle (a mark): under rule A it is not drawn in a charge.
- **Cost, first (this is the new brightness):** the core line's colour is capped at the aura rim's peak (no whiter), its area is a thin strip, and the flash register counts it at its own size (RL-318). Gate: the analyser at 2.5 in both modes on a scripted tier 1 to 4 power-up, day and night. Not built until Tools' native capture can read the High tier.

### 4. Water pushed back

- **High:** over the sea a powered-up fighter holds a **dished bowl in the surface** (the waterline dips under them, a foam rim, two thin rings running out and slowly widening). The bowl's depth and width follow the tier (a body height at first, up to four at the top). **Spray off the rim at the top tier stays under the rim's own height**, so the Low twin's flat foam rim covers the same ground. **Rendering's answer (section 8): yes.** The sea is one mesh sheet whose vertex stage already lifts it (the crest, the slosh, up to 6 wave rings); the bowl is one more lift of that kind (centre, radius, depth and rim height as uniforms set each frame in `water.gdshaderinc`, Rendering's file: my park carries a grant for it, or Rendering adds the hook), and the foam rim follows from the hard foam band the rings already use. The sim's water stays the truth.
- **Low twin: the same bowl.** Because it is a vertex lift and not lighting, it works on the Low tier at almost no cost, so **both tiers show the bowl itself** (the notch twin is dropped). The foam rim and the two rings are drawn as flat quads on both; **only the top tier's spray off the rim is High**, under the rim's height. How round the bowl reads depends on the near tiles' vertex spacing: checked in slice D.
- **Same read** (identity): bowl radius, rim height, rings' timing. Drawing never feeds the sim.

## The light: Rendering owns every light, VFX says what each energy emits

**Settled (Rendering's `forward-plus-plan.md` sections 8 and 9, the EP on 21 December).** Rendering owns every light in the world and the Low twin of it: on High, **one banded point light per powered-up fighter, no shadows, in the saved aura's colour**, its reach growing with the power tier, drawn through the shared band ramp (well under 0.1 ms each on Orb's PC, Rendering's estimate); on Low, the energy-tint uniform in the same ramp, reading the same emit data, so the two tiers agree on what glows and how strongly. **VFX gives the emit data** (colour, strength by tier, shape) and **keeps the energy's own drawing** (shells, rocks, cracks, bowl) on both tiers; **VFX never adds a light node or a lighting term.** The table is that emit data, as VFX's first numbers; Rendering reads it and may change the units.

| Energy | Emits | Colour | Reach on the world | Peak | Rise | Steady |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Standing aura (charge, attack, struggle) | Two-band light on the ground, rocks, dust and building faces near it | The saved colour set's first colour; the partner swap applies | Two body heights along the ground, one up | No brighter than the aura rim's own peak | 6 ticks or more | Yes; reduced motion: no drift |
| Crack glow (tiers 3 and 4) | A faint rim on what lies on the crack, not a light onto the world | Same | Half a body height | The core line's peak, at tier 4 only | 6 ticks or more | Yes |
| Beams and blasts | Not set here: the beam's and the blast's own pages (`beam-look.md`, `blast-cloud.md`) say; the same fields apply | Fighter's own beam colour | — | Under the register's flash weights | — | — |

**Two-band light on my pieces uses Rendering's shared band function** (the same ramp and edges as the world's), so the scene shows one kind of banding: the dust, rocks and crack rim ask that function for their bands and keep no ramp of their own (combined review, 21 December). The "light pool" of the A/B table is this light, not a separate effect. Reduced motion and Reduce flashing keep the light and still it; neither mode removes it unless the flash check says so.

## Rules from the stand-in's list, and where they land

| Rule | Here |
| :--- | :--- |
| One look at two strengths | Each part names its Low twin |
| Cel-shaded and crisp; none of the rejected list | Every new thing is banded and hard-edged; the far shell is a flat band. No haze, no blur, no volumetric fog, no dissolves (pieces rise from and settle into holes) |
| Nothing the player needs in one tier only | Cover is identity; no piece meets a fighter's box; the dust has a height limit |
| The saved aura is the same aura | The identity list and its three checks |
| Drawing never feeds the sim | Drawn from fighters' state and the match seed; no `S.rng`, no hash |
| Brightness costed first, both modes | The emission table; crack glow gated before a build |

**Legal's old caps (RL-239, RL-240) are look rules, now Orb's creative direction (RL-258).** I keep them as defaults: uneven, no ring, no wind lines, the beat no faster than one in 2 seconds. The cloud sizes are decided: the first picture is 24 and 48 with the conditions above.

## Order of work

0. **Tools' native capture** (the look gate and flash gate cannot see the High tier without it). 1. The small Low-tier changes (the per-puff tint on dust and the flat crack tint, with the three crack steps): one park, flash both modes. 2. High, slice A: the shells and the contact line. B: rocks, holes and lit dust (with the cap). C: the crack glow. D: the water bowl, both tiers (needs the `water.gdshaderinc` hook: a grant in my park, or Rendering adds it). 3. Before slice A's look, **Performance's number** for the three shells and a 96-rock pane. Each slice: patch, `effects_check` identity rows, a three-picture side-by-side, flash in both modes, A and B pictures of the same power-up for Orb.
