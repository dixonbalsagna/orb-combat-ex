# Crater and trench walls: layers of the ground (Art, 2026-12-19)

Brief: the EP's, from Orb's playtest of 19 December, item 11 ("make a crater look like its actually blasted out layers of the terrain") and item 14 (a road zig-zags over a crater). Rendering builds from this. It replaces, for dug ground, the two-ring walls of `docs/art/crater-look.md`; the lip, the scar and the haze stand.

## The one rule that stops the smearing

**Any ground whose surface is more than 8 units below where it was is drawn as layers, never as the ground.** No ground pattern, no patches, no paving, no lane dashes, no cracks, nothing stretched down a wall. That is every part of a crater or trench: walls, slopes and floor. Road markings are laid in plan (top-down) coordinates and stop cleanly at that 8-unit edge. Ejecta heaped more than 8 units **above** the old surface is flat loose earth (the topsoil and subsoil tones below), with no markings either.

## The bands

Each band is a layer at a fixed depth, so a shallow crater shows only the top layers and a deep one reaches rock. That is what makes it read as blasted through.

| Band | Depth below the old surface | How it lies |
|---|---|---|
| 1, topsoil (or paving) | 0 to 24 units | follows the old surface |
| 2, subsoil | 24 to 90 | follows the old surface |
| 3, rock | 90 and deeper | **level**, by height above sea: tones A and B alternate every 60 units, so two craters on one hill line up, as the G2b strata do |

24 units is about 5 px at 360p from the Pile-On camera (10 at 720p). The thicknesses are the same for every crater size.

## Tones per biome

All from `data/art/biomes.json` except the paving greys. Order: topsoil, subsoil, rock A, rock B.

| Biome | 1 | 2 | 3A | 3B |
|---|---|---|---|---|
| Paved (city, village street) | `#767a88` | `#4b4f5c` (road base) | the biome's subsoil (plains `#6b5338`) | the biome's `rock[1]` (plains `#7e7a6e`) |
| Plains | `#4e7c36` | `#6b5338` | `#7e7a6e` | `#5a574e` |
| Forest | `#335a2a` | `#4e3a28` | `#6e6a5e` | `#4c4a42` |
| Jungle | `#264e2a` | `#4a3626` | `#5e6e5a` | `#404e40` |
| Wetland | `#436038` | `#4a4232` | `#6e6e62` | `#4a4a42` |
| Savanna | `#c0a650` | `#a8643c` | `#b0a08a` | `#645a4c` |
| Tundra | `#53664c` | `#5a5448` | `#777472` | `#504d4e` |
| Taiga | `#3c5446` | `#4a4036` | `#6c6e72` | `#4a4c52` |
| Highland | `#4c5640` | `#4a4234` | `#8c8070` | `#5e5648` |
| Mountains | `#3a5c34` | `#5a5448` | `#7e786c` | `#524e46` |
| Desert | `#d8b868` | `#a07a44` | `#d29a5a` | `#8a5634` |
| Beach | `#d8c088` | `#a89060` | `#857c70` | `#5f584e` |
| Ice sheet | `#ebe8e2` (snow) | `#485765` | `#2f6a84` (deep ice) | `#1b3f57` |
| Sea ice | `#e3e4e0` | `#485765` | `#2f6a84` | `#1b3f57` |
| Volcanic | `#43404a` | `#2e2c32` | `#6a666e` | `#4a464e` |

Mountains have thin soil: band 1 to 10 units, band 2 to 30, rock from there.

**Light,** flat, one step per wall facet against the same sun as the slopes and the lip: facing it, the tone mixed 15% toward `#fff4dc`; facing away, mixed 30% toward `#0d0f18`; else the tone. **Floor:** the tone of the band at the floor's depth, mixed 20% toward `#0d0f18`, with the flat stripes of `crater-look.md`. **The dark floor (changed after Rendering's first stills, 19 December): nothing on a dug wall or floor is darker than L\* 20 as it reaches the screen:** after the facing step, the world's light (night included) and any other darkening, and before haze. It was L\* 14 on the tone before the world's light, which let night walls go to near black. The four tones per biome are unchanged. **No smooth darkening or fade lies across dug ground:** any shadow, soot or tone laid over it comes in flat hard-edged steps or not at all.

## The edge between bands

**Slightly broken, never soft.** Each boundary is a line of straight segments, 48 to 96 units long, stepping up or down by at most 6 units, set by a hash of the planet position, so it never moves with the camera. No gradient, no blur, no noise texture. The 1 px antialias allowed for cracks (`crack-tones.md`) is **not** used here: these are flat faces.

**Variation along the wall: only that jitter.** No tone changes, stones, roots or gaps along a band. The layers read because they are clean and continuous. Band 1's top is the crater's rim; keep the lit lip strip on it as `crater-look.md` has it.

## For trenches, haze and both looks

- A slide trench takes the same bands; a beam trench takes them burnt (next section). A shallow one (under 24) is topsoil only; the slide-trench floor tone of `crack-tones.md` section 3a is band 2's, so it agrees.
- A flat scar (burn with no digging) is unchanged: it is not dug.
- Haze applies by the same ground-distance steps as the ground around it. Nothing moves or flickers, so the reduced look is the same.

## A beam's trench is burnt (ruling, 21 December)

QA's audit (TR-6) found that this page hid the burn on anything dug, and every beam digs. **A beam's trench must look burnt after the glow has cooled; a slide trench stays plain.** Every face a beam cut takes the burn: the floor is the burn tone itself, each wall band is mixed 45% toward it (so the beds still show faintly), and outside each edge lies a scorch strip, the burn tone mixed 35% toward the ground's own, hard-edged and ragged, a third to a half of the half width with tongues reaching farther. Its lip is low and smooth, with no loose pieces. Flat tones, no fade, nothing below L\* 20. For Rendering: the burn is drawn on dug ground for beam records.

| Ground | Burn tone | L\* | And |
|---|---|---|---|
| rock, paving | `#463a37` | 26 | |
| soil, turf, forest, wet ground | `#40322a` | 22 | |
| sand | `#4f6b5e`, fused glass | 43 | one hard pale streak `#a9c4b0` along the floor |
| ice, snow | `#3d6f86`, melted and frozen again | 44 | one hard pale streak `#b8dde8` |

## What I have not seen

The playtest's own stills, and these bands in the engine. The depths (24, 90, 60) are chosen for the read at Pile-On distance and want one look-gate still of a deep city crater and one of a plains crater.
