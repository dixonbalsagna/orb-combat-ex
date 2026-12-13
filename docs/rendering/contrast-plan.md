# The contrast side of G4: a plan (desk only)

Rendering, 2026-12-09, on the EP's brief. Read only: no runs and no captures were made for this. Basis:
- Tools' read of the 42 locked-mode clips on 86d0af0cb (`docs/tools/runs/86d0af0c/README.md`);
- Camera's job 3 plan and motion trace (`docs/camera/job3-plan.md`, `docs/camera/runs/b2f45a59/job3-motion/`);
- the analyser's rule (`tools/flash/wcag.js`, `docs/tools/flash-check.md`);
- the ground shader (`render/shaders/terrain.gdshaderinc`);
- Art's palette (`data/art/biomes.json`);
- my own earlier trials (`docs/rendering/pending/calm-ground-trial/`, `calm-ground-on/`, `calm-windows-trial/`, `calm-tones/`).

**Reduce flashing is the default look.** Every knob below acts only under Reduce flashing, so each one changes what most players see, and each needs Orb's yes on a picture before it lands. With Reduce flashing off, the picture stays the same frame for frame.

## What the analyser counts, and what follows for the ground

A pixel makes a change when its relative luminance rises or falls by 0.10 or more within one second, and the darker state is below 0.80. A flash is a pair of opposing changes. It counts only when about a quarter of a 341 x 256 window changes together, which is about 2.8% of the frame.

Two things follow:
- **Soft edges don't help a moving camera.** In the over-line stretches the camera crosses 1.2 to 5.4 screen widths a second (Camera's trace: 0.02 to 0.09 widths a tick). So any ground feature narrower than that is crossed within the analyser's one-second memory. The pixel changes by the whole step whether the step is hard or ramped. Only the size of the step in luminance matters.
- **Colour can stay.** The general flash rule reads luminance only. The red-flash rule found nothing in any of the 42 clips. So a knob can keep each tone's hue and saturation and change only its luminance.

## The steps in the ground today

The table gives relative luminance (Y, 0 to 1) of Art's tones at full light, before the world's light dims them at dusk and night. It's my arithmetic from `data/art/biomes.json`. Rows marked bold are over 0.10.

| Biome | Ground lit to shade | Rock lit to shade | Snow above lit rock | Strata line on lit rock |
| :--- | ---: | ---: | ---: | ---: |
| mountains | **0.18** | **0.29** | **0.40** | **0.14** |
| highland | **0.13** | **0.27** | **0.40** | **0.14** |
| desert | **0.39** | **0.25** | **0.39** | **0.14** |
| savanna | **0.34** | **0.26** | **0.41** | **0.14** |
| beach | **0.36** | **0.23** | **0.44** | **0.12** |
| plains | **0.26** | **0.16** | **0.51** | 0.10 |
| tundra | **0.16** | **0.15** | **0.54** | 0.09 |
| forest, taiga, wetland, jungle | **0.14 to 0.18** | **0.11 to 0.15** | **0.55 to 0.58** | 0.07 to 0.08 |
| volcanic | 0.08 | **0.11** | **0.63** | 0.05 |

Other steps in the shader, by the same reckoning:
- the three depth steps (DEPTH_STEP 1.1 to 0.94) move a bright desert pixel by about 0.08;
- a crater's inside is the subsoil (dark), so its rim against lit ground is a step of 0.16 to 0.44 (0.09 on volcanic);
- the lit lip and the eight-sided wall tones add steps of the same order as the facets.

At dusk the world's light scales every step down, but on rock and bright ground the facet steps stay over 0.10 until the light is quite low.

**So the facets are the ground's main source.** The ground's normal against the sun picks the lit, mid or shade tone, so a rippled slope is a field of hard steps of 0.15 to 0.39. That fits Tools' scenery: "faceted rock", "banded dark ridges", "jagged ridges", "a banded rocky slope". The snow edge is the largest single step, then crater rims, then the strata.

## What the calm-ground trial already taught

`calm-ground-trial` (2026-12-03) isn't on main; its code is parked with the switch off. It did two things under Reduce flashing:
- **bands:** lit and shade halfway to the mid tone, softer rock and depth steps, strata at 0.85;
- **a value range:** every ground pixel kept 40% of its distance in brightness from one reference.

It cleared two of three F windows (rushcity 880, ai-9 600). But the look went darker and muddier: sand to muddy ochre, grey city ground to slate, pale cliffs to olive-grey. `calm-ground-on` has waited since 2026-12-05 for Orb's yes, which I don't expect.

The muddiness came from the value range: one reference for every biome pulls bright sand and dark grass toward the same middle. The bands alone were a small change to the look, but they halved the steps, and that isn't enough at full light: mountain rock's 0.29 halves to 0.145, still over.

## The knobs, each under Reduce flashing only

All four apply the same rule: **cap each step around the biome's own mid tone, not one reference.** Each knob is one constant in `render/core/look.gd`, read by `terrain.gdshaderinc` (and its tile and far variants). It's switchable by a local page word for trials, like `calmground`.

| Knob | What it does | Stretches it reaches (Tools and Camera, 86d0af0cb) | What it costs the default look |
| :--- | :--- | :--- | :--- |
| **A. The facet step cap** (`CALM_STEP`, 0.08). **Not recommended, no question open** (EP, 2026-12-12) | After the world's light, each ground pixel's luminance is held within ±0.04 of its biome's own mid tone (ground or rock), with hue kept. This covers the lit and shade facets, the rock bands, the strata (then at most 0.04 deep) and the depth steps. A step already under the cap is untouched, so at dusk and at night little changes. The mid tones stay exactly as now. | The faceted and banded rock: clash 627-681 and 792-846; ai-RIVAL-15 2564-2691; ai-PROTAGONIST-98 1437-1512; ai-PROTAGONIST-8 497-552; ai-PROTAGONIST-100 1631-1705; ai-RIVAL-29 1640-1659; ai-104 723-819 and 3180-3425 (a steep rocky town); blastdummy-PROTAGONIST 1207-1249 (rock under the rings). The pale slopes and ridge: ring four names 2728-2793; ai-PROTAGONIST-4 742-801 (Q). Up to 12 stretches. | **The largest look change of the four.** In daylight, bright hills lose most of their lit and shade modelling: desert's 0.39 becomes 0.08, mountain rock's 0.29 becomes 0.08. So slopes read flatter and the 3D read leans on hue. Not muddy: each biome keeps its own mean value and colour, which is the calm-ground trial's fault avoided. Strata stay as a faint line. At dusk and night the change is small. Orb's taste call. |
| **B. The snow cap** (`CALM_SNOW`, 0.08) | Snow's luminance is held at most 0.08 over the lit rock beside it, at that light, with its cool hue kept. | blastdummy-RIVAL 97-192 (a snow ridge); plumeice 201-258 and 633-685 (snow-capped trees and the ground's snow). | **Peaks lose their white.** Snow reads as a pale blue-grey crown in daylight, not bright white. The snow on trees and snow patches is the cover's accent tone (`render/core/cover_meshes.gd`, slot 10), drawn by the cover shader, so it needs the same cap in `cover.gdshaderinc`, a second change. Orb's taste call. |
| **C. The calm crater** (`CALM_CRATER`) | A crater's inside, walls and floor stripes are held within the cap of the ground's mid tone around it, and the lit lip is off. | plumeice (the crater rim); ai-RIVAL-100 3361-3403 (a melee over a crater rim). | Craters read shallower: lighter inside, no bright lip. It moves away from Art's crater look (`docs/art/crater-look.md`), so Art should see it too. A new crater already fades in under Reduce (CRATER_CALM_S); this is the finished crater. |
| **D. The skyline** (`CALM_SKYLINE`; only if A to C leave the pale-ridge stretches over) | A pale hill's top within about 0.1 of the sky behind it, over the last few pixels of its silhouette. | ai-PROTAGONIST-4 742-801 (a pale ridge as the pair closes, Q); rushcity's house ridge against the navy sky (village houses, so it needs a building half too). | Hills lose some silhouette against the sky. This was the costly half of the calm-ground trial, so it comes last and only with evidence. |

**Not the ground's, so not in this plan.** They're named so the EP can route them:
- **pale and lit towers and houses:** rushcity, ai-39, ai-4, ai-106, ai-RIVAL-88, signaturedummy-PROTAGONIST, collapse. My calm-windows trial was "not a lever" (Tools); calm-tones' facades-toward-the-sky arm is measured and held.
- **blast rings and beam blooms:** VFX.
- **the beam's cut-in panel:** ai-PROTAGONIST-100, ai-RIVAL-29 3269-3324, signaturecity; VFX and UI.
- **the split's divider sweeping:** Camera.

## What this can reach, honestly

- **Of Camera's 40 stretches, the ground knobs could reach about 16:** A's 12, B's 3, C's 2 (plumeice is in both B and C).
- **Of the 6 quiet-camera stretches, they could reach 2, perhaps 3:** ai-PROTAGONIST-4 and plumeice 201-258, and perhaps blastdummy-PROTAGONIST 1207-1249, where the rock is under VFX's rings. The rest are effects, the cut-in panel, or unknown (signaturedummy-RIVAL 1322-1378, "contrast or effect").
- **A stretch with both ground and towers or effects** may need both halves. A alone may not bring it under.
- **The knobs and Camera's change 2 (the later split line) multiply:** fewer sweeps, each over smaller steps. On the F stretches they should be read together, not one after the other.
- **Pass counts on this set follow the fights the seeds make** (Tools: 15, 24, 15 over three reads). So the trials below are like for like: same build, same fights.

## The trials, after Orb is done

**1. Build.** I'd re-cut calm-ground-trial's wiring onto main: the `flash_calm` hook in `planet_view.gd`, the page words and the uniforms. I'd replace its value range with knob A, and add B and C, each as its own constant and switch, off by default. Render only, so golden-neutral. The patch would be about 150 lines across `look.gd`, `planet_view.gd`, `main.gd`, `terrain.gdshaderinc` and `cover.gdshaderinc`.

**2. Like-for-like captures.** The 42-clip read's stretches belong to 86d0af0cb's fights; window 10 has moved them since. So I'd capture on a scratch web export of 86d0af0cb with the patch applied (it's render code, so the fights are Tools'). Then I'd re-capture two clips without it, to show my export reproduces Tools' numbers, as Camera plans to.
- Tools' `run-pixels`, Reduce flashing, four readings, as windows of the clips (`--skip`, `--ticks`):

| Arm | Windows | Captures |
| :--- | :--- | ---: |
| control (86d0af0cb alone) | rushcity 186-236, clash 627-681 (reproducing Tools' reading) | 2 |
| A | the 12 windows in A's row | 12 |
| A + B | blastdummy-RIVAL 97-192, plumeice 201-258, plumeice 633-685 | 3 |
| A + C | plumeice 633-685, ai-RIVAL-100 3361-3403 | 2 |
| A + B + C | all 16 windows | 16 |
| normal mode, every knob on | two windows, which must be frame-identical to the control | 2 |

- That's 37 window captures, one at a time, through Tools' guarded launcher, below-normal, each under a time limit. About 3 hours.
- On the F windows, add Camera's later split line as a fifth arm if Camera's change 2 is built by then (a page word, no build change).

**3. The look gate, for Orb (through the EP).** Stills from the same windows, main against each arm, in both flash modes:
- crops without fighters, tracked, for Orb's taste;
- stills with fighters, git-ignored.

The pictures that matter most are knob A on a lit desert or mountain slope in daylight and at dusk, knob B on a snowy peak, and knob C on a crater. Every pair must differ where the knob acts, and normal mode must be identical.

**4. Then the usual:** the render gates, golden-neutral, a park with the records, and the arms' numbers beside Tools' and Camera's. Nothing lands without Orb's yes, because Reduce flashing is the default look.

## The order I'd suggest

1. ~~A, the facet step cap, because it reaches the most stretches and its look cost is the one Orb must judge first.~~ **Not recommended, no question open** (EP, 2026-12-12): it gives up the shape in the rock, clears one stretch of the transform clip and makes another (last section). Orb is not being asked.
2. **B, the snow cap,** on the three snow stretches.
3. **C, the calm crater,** on the two crater stretches.
4. **D, the skyline,** only if A to C leave the pale-ridge stretches over.

*(As planned before the answer; A is closed.)* If Orb rejects A's flatter daylight hills, a gentler A (the cap at 0.10, or only on rock) reaches fewer stretches. Then the camera has to carry more of G4.

## After the fair rebake landed (Tools' revert read, 2026-12-10)

- **The finding.** Tools reverted the landed commits on 8a36c8644 one at a time (`docs/tools/runs/8a36c864/ground-test/`). The fair rebake (4f1e119bb) moves the transform clip from 3.5 to 4 in locked Reduce mode, and its first stretch runs longer: 256-343, against 256-307. The calm rebuild changes nothing. The clip fails with and without the rebake.
- **Tools' reading, not yet tested.** Marks near the fight now show within a frame or two. So the ground's brightness change lands inside the counted stretch, where before it often came after the stretch.
- **The rebake stays.** Feet on the ground matter more (EP).
- **Open, after Orb's test: does knob A cover it?** That depends on which marks change the ground in 256-343.
  - In `terrain.gdshaderinc`, A's cap runs before the marks are painted (line 230, against craters from 263, rubble from 316 and scorch from 331). So A caps the plain ground and its depth steps, and nothing painted over them.
  - A crater's inside and its rim rubble are capped only by C, and C worsened the night windows.
  - Scorch is already held by the calm char gain. The tile ground's rubble heaps have no knob.
  - To settle it: one capture of the transform window with A on, then a look at which mark kinds land in that stretch. This runs only once Orb is done.

## Answered: knob A doesn't cover the transform clip, and no mark lands there (2026-12-12)

**The stretch is the view moving: the split line swinging round and the world turning, with pale ground and dark sky trading places. It isn't marks and it isn't facets.** So knob A isn't the answer for this clip, and the stretch is for Camera.

Captured on main at `893c89b95`, `transform` at seed 12345, Reduce flashing on, main's data, Tools' page words (`planet=7&meteor=loud&tiles=1`). The fight is the one Tools read: the same two stretches, 256 to 343 and 1240 to 1297.

### Which marks land in it: none

The fight's marks come at ticks 1, 121, 787, 921 and from 1223 on. **None between 200 and 360.** So "fresh marks now show inside the stretch", the likely reason given above, isn't what makes this stretch fail on today's main. What the rebake changed at 8a36c8644 is still not known.

### Knob A (`calmstep=1`), inside the same seconds

Flashes a second on the primary reading, with the stricter area test in brackets. Each cell is full scale / half scale.

| Ticks | | 960 by 540 | 1024 by 768 |
| :--- | :--- | :--- | :--- |
| 255 to 343 | as it is | 3 (3) / 3 (3) | 3 (4) / 2 (3) |
| | **A on** | 3.5 (3.5) / 2.5 (3.5) | 3 (3) / 3 (3) |
| 1225 to 1297 | as it is | 3 (3) / 3 (3) | 2.5 (3.5) / 2.5 (3.5) |
| | **A on** | 2 (3) / 2 (3) | 1.5 (1.5) / 1.5 (1.5) |
| 606 to 654 | as it is | 0.5 (0.5) / 0.5 (0.5) | 0.5 (0.5) / 1.5 (1.5) |
| | **A on** | 0.5 (0.5) / 1.5 (1.5) | 2.5 (3) / **3.5 (3.5)** |

- **A doesn't clear the first stretch.** It moves it half a flash either way.
- **A clears the second one** (a fast pass over a lit rock face and green hills, where facets are the change).
- **A makes a new one**, at 606 to 654. My reading, not tested: with its facets gone a slope is one even tone, so more of it crosses the line at once when the view sweeps from ground to sky.
- The clip fails with A and without it.

### What the first stretch is

| | 960 by 540 | 1024 by 768 |
| :--- | :--- | :--- |
| As it is | 3 | 3 |
| Scenery alone (no bodies, effects, interface or opened houses) | 2 | **3**, its changes at the same ticks as the clip's |
| Camera held from tick 186 | 3 | 1.5 |

Between ticks 272 and 343 the screen splits as the fighters fly apart, and the dividing line swings from upright to nearly level and back to upright. Grey ground and navy sky change sides as it goes.

**The held picture isn't still here.** The camera is held exactly, but the world under it turned 45 degrees between ticks 246 and 342 (measured), because the fight's line turns on the planet as the two fly apart. So the 3 at 960 by 540 doesn't show an effect at fault.

### Limits

One clip, one fight, one build. Two of the arms were 400 ticks long, enough for the first stretch only.
