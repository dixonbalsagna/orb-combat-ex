# contrast-knobs: three Reduce-mode ground knobs for G4, each its own switch, all off

Rendering, 2026-12-09, on the EP's go for `docs/rendering/contrast-plan.md` (order A, then B and C; D only if needed).

`contrast-knobs.patch` (208 lines, sha1 6993d143edc40f6d93f61192b69f26faa63094be) applies on main 260db9503. It has 0 CRLF. It touches five files:
- `render/core/look.gd`: the knobs, beside the other calm constants;
- `render/core/main.gd`: three local-only page words;
- `render/core/planet_view.gd`: the switches and `_calm_knobs`;
- `render/shaders/terrain.gdshaderinc`: A, B and C on the ground;
- `render/shaders/cover.gdshaderinc`: B on the cover's white accent.

It's render only, so golden-neutral.

**All three are off, so the default look doesn't change.** Each acts only under Reduce flashing (`PaneWorld.flash_calm`), and Reduce flashing is the default look. So turning one on changes what most players see, and needs Orb's yes on a picture. Art sees C at the same time Orb sees A (the EP routes both).

## The knobs

Each caps a step in relative luminance, after the world's light, around the biome's own tone, with hue kept. That's the plan's lesson from the calm-ground trial, whose one shared reference made it muddy. A step already under the cap is untouched, so at dusk and at night little changes.

| Knob | Constant (on, cap) | Page word (local builds) | What it does under Reduce flashing |
| :--- | :--- | :--- | :--- |
| A | `CALM_STEP_ON`, `CALM_STEP` 0.08 | `calmstep` | Each ground pixel within ±0.04 of its biome's own mid tone (the ground's, or the rock's where the slope makes rock). That covers the lit and shade facets, the strata lines and the depth steps. The step between a biome's ground and its rock stays, since that's two mid tones. |
| B | `CALM_SNOW_ON`, `CALM_SNOW` 0.08 | `calmsnow` | Snow on the peaks at most 0.08 over the lit rock beside it. The cover's accent, when it's white (spruce snow, snow patches; not flowers or the lava's glow), at most 0.08 over the cover's lit vegetation. |
| C | `CALM_CRATER_ON`, `CALM_CRATER` 0.08 | `calmcrater` | A crater's inside, walls, floor stripes and the rubble on its rim within ±0.04 of the ground's mid tone, and no lit lip. |

The shader converts the cap to the colour before the world's light by the light's luminance (`calm_l`), so the cap holds after it.

## The readings

**Knob A alone clears 12 of the 15 failing windows.** Knobs B and C never helped beyond A, and each made one window worse. So I'd put A to Orb and leave B and C off.

The windows were chosen like for like with Tools' read on 86d0af0cb. The capture build was 86d0af0cb with this patch (the files it touches are the same there as on 260db9503), so the fights are Tools'. The knobs were switched by page word on one build. Each window starts 130 ticks before its stretch, for the analyser's warm-up. Each cell is primary / area-15% / 2 s memory, the worst of four readings (960x540 and 1024x768, two scales each); the line is 2.5 / 3 / 3.

| Window (Tools' stretch) | Kind | Control | A | A+B | A+C | A+B+C |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| clash 627-681 | F, faceted rock | 3 / 4 / 3 FAIL | **1 / 1.5 / 1** | | | 2 / 2 / 2 |
| clash 792-846 | F | 3.5 / 3.5 / 3 FAIL | **0.5 / 1 / 1.5** | | | |
| ai-RIVAL-15 2564-2691 | F, banded rocky slope | 5 / 5 / 5 FAIL | **2 / 2 / 3** | | | 2 / 3 / 2.5 |
| ai-PROTAGONIST-98 1437-1512 | F, banded dark ridges | 4 / 4.5 / 4.5 FAIL | **2 / 3 / 2** | | | 1 / 1.5 / 2 |
| ai-PROTAGONIST-8 497-552 | F, jagged ridges | 4 / 4 / 3 FAIL | **2 / 2 / 2** | | | |
| ai-104 723-819 | P, a steep rocky town | 3 / 3.5 / 3.5 FAIL | **1.5 / 1.5 / 1.5** | | | |
| blastdummy-PROTAGONIST 1207-1249 | Q, rock under blast rings | 3 / 4 / 2.5 FAIL | **2 / 3 / 1.5** | | | |
| ring, five bodies 2728-2793 | P, a big pale slope | 2.5 / 3.5 / 1.5 FAIL | **1 / 1 / 1.5** | | | |
| blastdummy-RIVAL 97-192 | F, a snow ridge | 3 / 3 / 3.5 FAIL | **2.5 / 2.5 / 2.5** | 2.5 / 2.5 / 2.5 | | 2.5 / 2.5 / 2.5 |
| plumeice 201-258 | Q, snow-capped trees | 2.5 / 3.5 / 1.5 FAIL | **1.5 / 1.5 / 0.5** | 2 / 2 / 1 | | 2 / 2 / 1 |
| plumeice 633-685 | P, snow and a crater rim | 2.5 / 3.5 / 2.5 FAIL | **2.5 / 2.5 / 2.5** | 3.5 / 3.5 / 3.5 FAIL | 2.5 / 2.5 / 2.5 | |
| ai-RIVAL-100 3361-3403 | L, a melee over a crater rim | 2.5 / 2.5 / 3.5 FAIL | **2.5 / 2.5 / 2.5** | | 3.5 / 3.5 / 3.5 FAIL | 3.5 / 3.5 / 3.5 FAIL |
| ai-RIVAL-29 1640-1659 | L, a rock face | 3.5 / 4.5 / 3.5 FAIL | 3 / 3 / 2, over the gate | | | |
| ai-PROTAGONIST-100 1631-1705 | F, the cut-in panel closing | 4 / 4 / 4 FAIL | 2 / 3.5 / 2 FAIL | | | |
| ai-104 3180-3425 | F, two panes and the divider over a town | 5 / 5 / 4 FAIL | 4.5 / 4.5 / 4 FAIL | | | |
| ai-PROTAGONIST-4 742-801 | Q, a pale ridge | 2 / 3 / 1.5 pass (Tools: over, 3) | 1.5 / 1.5 / 1 | | | |

- **The controls reproduce Tools' read.** 15 of the 16 windows read as Tools' stretch, or within half a point (ai-RIVAL-29 is half a point higher). ai-PROTAGONIST-4 reads a point lower: it passes in my window, where Tools read it over the gate.
- **A capture reproduces itself.** A second control on ai-RIVAL-100 read the same, 2.5 / 2.5 / 3.5.
- **Where A doesn't reach:**
  - ai-PROTAGONIST-100: the beam's cut-in panel (VFX and UI);
  - ai-104 3180: two panes and the divider over a town (towers and Camera);
  - ai-RIVAL-29 drops to over the gate: a launch, with Camera's launch shot chasing.
- **C made the crater window worse.** In the worst second, A alone keeps the control's five changes, and A+C adds an up and a down at window ticks 177 and 182, just past the stretch. There the camera eases over a rock peak against the night sky. C lifts the crater's dark inside toward the ground's mid, and against that sky the step grows past 0.10. A cap around the ground's own tone doesn't see the sky behind.
- **B made plumeice 633 worse,** by a point on every reading, and never helped beyond A. Its look cost on the trees is high (below).
- **Starvation (RL-131):** every capture ran 2.6 to 5.6 frames a second, so none is void. Load before and after is on each line of the record. 46 captures in all, 09:41 to 12:16, one at a time. Camera's and the EP's runs went on alongside.

## Look cost

Crops without fighters (tracked): `img/`, main above the knob, same frame. Stills with fighters (git-ignored): `docs/rendering/img/contrast-knobs/`.
- **A** (`A-rock-t646`, `A-clash-cliff-t820`, `A-pale-slope-t2760`): bright lit faces come down toward the mid tone and dark shade faces come up. So rock and slopes read flatter, with less light-and-shade form.
  - Each biome keeps its colour and its mean value. It isn't the calm-ground trial's darker, muddier ground.
  - The largest change in a frame is 17 to 46 of 255.
  - In these night-and-dusk windows the change is moderate. In full daylight on bright sand or mountain rock it would be larger: the steps there are up to 0.39 (contrast-plan.md).
  - On the ice biomes Art's shade facet is 0.72 below the lit one, so under A ice reads nearly one even white. None of the windows read here is on ice.
- **B** (`B-snow-trees-t660`, `B-snow-ridge-t150`): the snow caps on the spruces turn mid-grey. The cap is the lit vegetation's dark green plus 0.08, so the trees lose their snow. The ridge's pale ground changes little. I don't expect B as built to pass Orb's taste, and it doesn't earn its cost (above).
- **C** (`C-crater-t660`): the crater's dark floor band and rim come up toward the ground's grey, so the crater reads shallower. Art's crater look is softened. C doesn't earn its cost either (above).
- **Normal mode is untouched.** clash-normal with all three knobs on is byte for byte the same as without, in all 390 frames (195 at each size).
- **Flash:** the readings above are the analyser's own; nothing in any arm dissolves, fades or blurs.

## Checks

- **Off is golden-neutral.** On 260db9503 + the patch, knobs off, render `determinism.gd` gives the same finals as clean 260db9503: 3281c6876088adea (seed 12345) and 88b4ebd6b45ece89 (seed 4). `--intro` passes.
- **The EP's render gate set** on 260db9503 + the patch, knobs off, one job at a time, each under a time limit: all 25 runs exit 0, horde_draw 69,566 checks with 0 failed, and validate.js 0 errors.
- **Every knob on, headless** (`feet_check --seeds=1 --calmstep --calmsnow --calmcrater`): no script error, and the feet pass. Shaders don't compile headless.
- **The shaders compile in the web build.** The ground draws under each knob, with its shapes unchanged (the stills).
- **The patch:** 208 lines, 0 CRLF, applies at HEAD 1e1ec55b8 (`git apply --check` at the repo root). It touches no line of the fair-rebake patch.
- **A gap found in passing, not changed here:** `planet_view.gd set_calm` returns when the calm hasn't changed. A ground material made again during a session (a new match length) keeps the shader defaults for `heat_gain`, `char_gain` and `calm_ease` until the calm toggles. So the grooves' calm form may be lost after a rebuild under Reduce flashing. The knobs avoid it: `_calm_knobs` runs again with each new material.

## What I'd suggest

1. **Put A to Orb** with the three A crops, as Reduce flashing's ground. It clears 12 of 15 failing windows in these 16. If Orb rejects its flatter light and shade, a gentler A (a cap of 0.10, or rock only) reaches fewer.
2. **Leave B and C off.** Each made one window worse, neither helped beyond A, and B costs the trees their snow. If snow or craters need more later, both should hold their step against the sky as well as the ground: that's knob D's question.
3. **The three windows A doesn't clear** are the cut-in panel (VFX and UI), a town with the split's divider (towers and Camera), and a launch shot (Camera's change 1).

## Records

`docs/rendering/runs/260db950/contrast-knobs/`: the readings, the scripts and the windows.
