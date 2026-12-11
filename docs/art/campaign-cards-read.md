# Campaign toy: an art read of the globe and episode cards (Art, 2026-12-10)

Brief: the EP's. Orb picked the globe as the campaign map, with episode cards "procedurally generated". Read from the drawing code in `prototype/campaign-toy/index.html` and two stills through the guarded launcher (the card workshop and the globe screen, planet Everhold only). Numbers and rules for the stand-in; no paintings, no character design.

## The short verdict

It works. Time of day, place type, damage, weather and "who is waiting" all read at card size, and the globe reads as a planet. The weak spots are all small and cheap: a few shapes that read as the wrong thing (smoke as bubbles, clouds as loading bars, rings as a target), dark-on-dark at night, and colours that are not the game's.

## What reads and what doesn't

| Part | Reads | Doesn't |
|---|---|---|
| Sky and time of day | Three flat bands with a sun or moon: dawn, day, dusk and night are clear at a glance | Clouds as rounded pills read as progress bars |
| Skylines | City (slabs), town (gables), fallen (outlines): clear | A city on forest merges with the treeline into one dark mass; damaged is hard to tell from standing without the smoke; at night the slabs nearly vanish |
| Smoke and plume | Where something burned | Outlined circles read as soap bubbles or lens flare |
| Weather | Rain strokes | Snow dots read as stars or noise over a town |
| Ground | Beach, savanna, ice, peaks with snow | Desert dunes are smooth curves, which is not our faceted style |
| The posed figure | Pointing, fist and ready read at once; the pale rim holds it off the dark | Arms crossed reads as holding something (the arms merge with the body); the rings behind read as a target or hypnosis, and are the loudest thing on the card; the crossed figure floats |
| Words and chips | Name, fight chip, lives, "To be continued" all read | The partner diamond (0.6) is too small |
| Globe | Land dots, routes, marks and labels read; the far-side inset helps | Reads flat (a disc, not a ball); the sea-ice dots at the top look like scattered specks |

## Fixes, in the toy's own functions

**Colours (use the game's, `data/art/biomes.json`).**
1. `globe` and `flatDots`: use each biome's `orbit` colour, Art's from-space tone (plains `#82b362`, savanna `#a8a25c`, forest `#3e7b4e`, jungle `#3e975c`, taiga `#497266`, tundra `#a1ac96`, wetland `#5a9286`, desert `#dbb781`, beach `#d6cfa6`, highland `#918486`, mountains `#8e8d86`, volcanic `#525361`, ice_sheet `#e6e6e3`, sea_ice `#bacbda`, ocean `#2f6894`).
2. `scenery` and `band`: ground = the biome's `palette.ground[1]` (plains `#70a246`, forest `#487a38`, desert `#d8b868`, beach `#d8c088`, taiga `#57705f`, tundra `#738868`, jungle `#386e36`, wetland `#5f804e`, savanna `#c0a650`, ice_sheet `#ebe8e2`, sea_ice `#e3e4e0`); for mountains, highland and volcanic use `palette.rock[1]` (`#7e786c`, `#8c8070`, `#4a464e`). Tree and bush shapes take `palette.vegetation[1]`.

**Shapes.**
3. Smoke and the volcano's plume: no outlines. Three flat octagons, filled `mixc('#6e6a70', sky[0], 0.3)`, radii 6, 8, 10, each offset up 9 and right 6.
4. Clouds: flat six-point lozenges, 24 to 40 wide and 7 tall, filled one step lighter than the sky band they sit in (`mixc(band, '#ffffff', 0.15)`), not near-white.
5. Dunes: replace the two curves with polylines of five points each (hard edges, ADR 0010 and our faceted style).
6. Landmark clock tower: draw an open belfry (a dark notch near the top), not a round face. `district-looks.md` has Legal's old condition that the bell tower has no clock face; the data now calls it "Clock Tower", so if a face is wanted, ask Legal (see below).

**Skylines.**
7. When a card has a settlement, draw the ground cover lighter and lower so the town stands out: tree colour `mixc(veg, INK, dark + 0.10 + row * 0.08)`, tree height at most `h * 0.14`.
8. Give every standing or damaged roof a 1-px top edge in `mixc(sky[2], '#f4f1ea', 0.2)`. This is what separates the town from the trees and the night sky.
9. Night only: one dim window (2 × 2, `#e0b45c`) on about 3 buildings in 10, none on fallen ones. No rows or grids.
10. Damaged: break at least 6 buildings in 10 (now under half), cut deeper (down to 0.5 of the height), and lean one by 6 degrees. The smoke should not be doing the whole job.
11. Fallen: outlines in `C.dim` at 1 px with the shape filled in the silhouette colour, and rubble wedges twice as wide. Now the white wireframe is the brightest thing on the card.

**Weather.**
12. Snow: 28 flakes, not 46, radius alternating 1.2 and 2.0, none inside the skyline's height; and lighten the ground by `mixc(g0, '#e8eef2', 0.35)`, so snow shows even without the flakes.

**The figure (`figure`, `character`).**
13. Draw the crossed arms as a second pass, rim then fill, on top of the body, so the forearms are outlined against the chest.
14. Make the head an octagon, not a circle.
15. Remove the three ellipses. In their place, two flat slanted wedges behind the figure in `mixc(sky[0], sky[2], 0.30)`; raise the existing slanted bars from 0.16 to 0.30.
16. Draw a floor band (bottom 12 percent, `sky[0]` darkened 0.3) and stand every figure on it; drop the extra lift for the crossed pose.
17. Partner diamond at 0.85, not 0.6.

**The globe (`globe`).**
18. Shade by facing, with the same draw calls grouped by biome and tone: `z > 0.75` full colour, `0.45` to `0.75` mixed 15 percent toward `C.sea`, below that 35 percent. It turns the disc into a ball.
19. Sea-ice and ice-sheet dots at radius × 1.25 so they tile into a cap.
20. A 2-px arc along the upper-left limb in `mixc(C.sea, '#9fbfcf', 0.35)`.

## What a real card would need from Art later

1. **A scenery kit per biome:** three flat depth layers built from the game's own cover shapes (`cover_meshes.gd` and the biome sheets), so a card looks like the place the fight begins.
2. **A skyline kit** from `district-looks.md`: the district shapes and the five landmarks, each with standing, damaged and fallen forms.
3. **Sky and weather from `data/art/sky.json`**, so a card's hour matches the match's.
4. **Posed fighters at card size** (Rendering and Animation), with Art's framing rules: feet on the floor band, the rim in the fighter's own lane colour, nothing over the face. A made fighter is drawn from their own parts.
5. **Card frames** (main story, side story), the earned-item icons, and the danger marks the recipe lists as not yet built.
6. **A readability pass** at pad distance (720p on a TV): every word at least 14 px, and every meaning carried by a shape as well as a colour (the colour-vision rule the energy lanes use).

## For the EP

- Whether the landmark may carry a clock face (RL-040's bell-tower condition against the "Clock Tower" name, RL-386) is Legal's call; I would draw the belfry either way.
- Not seen: the other four planets, the flat map (C), the band map (A), a controller at TV distance, or the card sliding in.
