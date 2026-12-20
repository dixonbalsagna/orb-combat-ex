# calm-ground-trial: calmer ground bands and skyline under Reduce flashing, a switch for Orb to compare

**RETIRED 2026-12-20 (the EP's call): never landed.** G4's last open reading is Camera's opening pace, not the ground or the windows; the calm levers that landed are HEAT_CALM, SPREAD_CALM, CRATER_CALM_S and CHAR_CALM.

Rendering, 2026-12-03. The EP's brief (G4, F stretches) from Tools' `docs/tools/g4-plan.md` "F: what's left", lever 1 (and the hill-and-sky half of lever 2).

`calm-ground-trial.patch` (128 lines, sha1 51baed3c) touches `render/core/look.gd`, `main.gd`, `planet_view.gd` and `render/shaders/terrain.gdshaderinc`. It applies on main 3486421c. Render only, so golden-neutral.

**Off by default: the default look does not change.** The page word `calmground` turns it on, on local builds only (a local-only word, like `calmwin`). It acts only under Reduce flashing (`PaneWorld.flash_calm`: Reduce flashing or reduced motion).

## Who owns the colours

The ground's colours are Art's (`data/art/biomes.json`, each biome's lit, mid and shade tones, read by `render/core/biome_look.gd`). How they are lit, stepped and hazed is Rendering's (`terrain.gdshaderinc`, which the globe ground uses too). World's data owns no ground colour, so this needs no World grant and no Art data change.

## What the trial does, under Reduce flashing only

1. **The bands** (`CALM_GROUND`; my parked calm-tones arm A, re-cut for today's ground):
   - the lit and shade facets come halfway to the middle tone;
   - the rock meets the green in a slope, not five hard steps;
   - the three depth steps run continuously;
   - the strata lines are fainter (0.85 instead of 0.62).
2. **The value range** (`CALM_GROUND_RANGE`, 0.4 and 0.28). After the world's light, each ground pixel keeps 40% of its distance in brightness from one reference, lit by the same light. Hue is kept.
   - Bright sand and dark grass come nearer each other.
   - A bright hill or cliff comes nearer the dusk sky (the skyline half).

Setting `CALM_GROUND_RANGE.x` to 1 leaves only part 1.

## The readings

Tools' `run-pixels` on the same match, Reduce flashing, 960x540 and 1024x768 at both scales (four readings). Each cell is the highest of each count over the four readings, as primary / 15% lower / 2 s memory, with the size the primary was worst at. The line is 2.5 / 3 / 3.

| Window | Main 3486421c | Bands only (range 1) | Range 0.6 | **The park (range 0.4)** |
| :--- | :--- | :--- | :--- | :--- |
| rushcity skip 570, 300 ticks | 4 / 4 / 2, FAIL (1024) | 4 / 4 / 2, FAIL (1024) | 4 / 4 / 4, FAIL (1024) | 4 / 4 / 1, FAIL (1024) |
| rushcity skip 880, 140 ticks | 3 / 3 / 1, over (both) | **2 / 2 / 1, PASS** | 3 / 3 / 1, over (960) | **1 / 1.5 / 0.5, PASS** |
| ai-9 skip 600, 120 ticks | 4.5 / 4.5, FAIL (1024) | 3.5 / 3.5, FAIL (1024) | **2.5 / 2.5, PASS** | **2.5 / 2.5, PASS** |

- **It clears two of the three windows,** rushcity 880 (broad sand facets) and ai-9 600 (a pale cliff beside the towers). Main reads the same as Camera's main in `docs/camera/pending/reduced-flight-frame/runs/g4-pairs-both-sizes.txt`.
- **It doesn't clear rushcity 570 at 1024x768 in any version.** What is left there is a ridge of pale village houses against the navy sky and the split's divider sweeping through. Neither is ground.
  - Camera's option 0 (`../../../camera/pending/reduced-pan-cap-flight/`) passes that window (2) but not the other two. The two may cover each other; that pair has not been read.
- **The range isn't monotonic.** 0.6 is worse than the bands alone on rushcity 880: edges that main had well over the line sit right at it.

Record: `docs/rendering/runs/3486421c/calm-ground-trial.txt`.

## The look cost, plainly

`img/ground-main-vs-trial.png` (main | the park; crops with no fighters: rushcity 880 frame 100, rushcity 570 frame 62, ai-9 600 frame 100, all at 1024x768).

- **The park is darker and muddier, not paler.** The golden sand turns a muddy ochre and the grass goes duller. The grey city ground darkens to slate, and the pale cliff in ai-9 turns a dark olive-grey.
- **The land loses its light at dusk.** The lit facets that give the hills their form mostly go, and the ground reads as one murky middle tone under the navy sky.
- **The bands alone** are a small change: the facets step more softly and the sand is a little dimmer.
- Orb rejects a washed-out default (`docs/ep/taste.md`). This is a different fault, a dull and muddy one, but it is a large change to the default look. I would not put it forward as the default without Orb seeing it, and I don't expect it to pass Orb's taste.
- The side-by-side stills and GIFs of all three windows show the fighters and stay in scratch (path in the report).

## Checked

- **Off is unchanged:** the trial build with the switch off against main, rushcity 880, Reduce flashing on: 0 pixels differ in 140 frames.
- **Normal mode is unchanged:** with the switch on and Reduce flashing off, against main: 0 pixels differ in 140 frames.
- **Gates** on main 3486421c + the patch, the switch off as it ships: the EP's render-gate set, all 25 runs (24 render checks and validate), and VFX's effects_check exit 0; 0 shader or script errors. One Godot run at a time, with a fresh data folder, below-normal priority.
