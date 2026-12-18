# Skylines that read at distance: Art's targets (Art, 2026-12-18)

Brief: the EP's. The landmarks the course turns toward should read as a new backdrop from 3,000 to 6,000 units away (docs/design/rulings-2026-12-15.md section 9; docs/ep/proposals/ground-speed-view-2026-12-16.md, "The course turns during the fight"). Sheets: `art/concepts/skylines/` (`city`, `town`, `harbour`, `ridge`; each .svg with a .png beside it; `gen.mjs` rebuilds; `numbers.json` holds the figures). Each sheet shows the landmark by day and by night at 3,000, 4,500 and 6,000 units, flat colour, hard edges, with the haze of `docs/art/ground-depth.md`. Landscape only. Rendered and read through the guarded launcher. They are drawn from the picture model of the ground-depth sheets (640 x 360, lens 672 px, a camera 150 units up, no tilt), not captured from the game.

## What the picture can hold (the number that matters most)

The top of the picture is **954 units up at 3,000 units, 1,356 at 4,500, 1,758 at 6,000**. So a landmark taller than about 950 units is cut by the top edge at 3,000; one taller than 1,350 at 4,500. 100 units of height is **22 px at 3,000, 15 px at 4,500, 11 px at 6,000** (at 360p; double at 720p). Make landmarks to these heights and the silhouette keeps its top at 4,500 and 6,000, which is where "a new backdrop" has to read: **city towers up to 1,300, harbour cranes 1,050, town 900, ridge peaks 600 to 1,500.** At 3,000 a city or a ridge is bigger than the picture and reads by its crop (a wall of towers, a mountainside); that is fine, as long as the lit and shade faces still read.

## What makes each one different from the others

| | Silhouette | Height | Edge | Day tones (lit / shade / roof) | Night |
|---|---|---|---|---|---|
| **City** | Many flat-topped verticals of different heights, two stepped towers, two spires, a clock tower with a roof in the middle. Wide. | up to 1,290 | Vertical, many | `#586078` `#363c52` `#2a2e40` | Many small warm points, spread through the whole height of the towers; the densest of the four |
| **Town** | A low row of pitched roofs, one hall with a broad roof, one thin chimney. | 900 (chimney); houses 300 to 400 | Pitched, a few | `#6a5a58` `#463c44` `#33303e` | A single row of warm points low down at about half the house height |
| **Harbour** | Long, flat warehouses with saw-tooth roofs, three cranes with a jib, a stand of thin masts, a sea band in front. | cranes 1,050; sheds 250 to 300 | Horizontal, with sparse thin verticals | `#4e5666` `#323846` `#262b38` | A thin line of warm points at the waterline only, and a point on each crane top |
| **Ridge** | No verticals at all: three or four peaks of different heights, one continuous sloping edge, a pale cap on each, lit on the left and shaded on the right. | 600 to 1,500 | Diagonal | `#867f72` `#4a463e`, cap `#e6eef2` | No warm points at all; a pale cap (`#8fa0b8`) and the stars show it |

The test for recognition: shut your eyes to the colour and keep the outline. City is the busiest outline; town is low with a spike; harbour is flat with a few poles; ridge has no vertical edge. Keep the four apart by outline first, tone second.

## Numbers for Rendering

1. **Haze for a landmark: one flat step for the whole of it,** from this table: **28% at 3,000, 36% at 4,500, 48% at 6,000** toward the sky's horizon colour. Never lighter than the ground step at its base (28%, 28%, 48% by the ground-depth steps), or it floats. The few units where the landmark's foot meets the ground take a thin strip in the ground's colour (about 3 px) so it stands on something.
2. **The haze may take away at most half of the near value contrast, and the lit face must stay at least 15 L* from the sky behind it.** Measured against the horizon band (L* 88): lit face 17 to 26 at 6,000, shade face 29 to 31; at 3,000 lit 24 to 36, shade 40 to 45. The ridge is the weakest (lit 17 at 6,000), because its rock is the lightest; do not go above 50% haze for a ridge. Peaks that rise into the upper sky read lighter than the sky there, a cap against a darker top.
3. **The least a part may be and still be seen:** 2 px wide at 360p (4 at 720p), which is **9 units at 3,000, 13 at 4,500, 18 at 6,000.** Masts are 26 units wide, chimneys 60, cranes 70, towers 100 to 180, so all pass. Anything thinner than 18 units that the shape depends on gets thickened, not dropped.
4. **The least height a landmark may have and still be a landmark:** the town is the smallest and has to read at 6,000: **101 px tall at 360p (202 at 720p)** for its chimney, 70 px for the houses' roofline (300 to 400 units is 34 to 45 px; the pitched roof is the part that shows). Do not make a landmark under 900 units tall that has to read at the far end, or give it a taller spike (a chimney, a spire, a mast).
5. **Night points:** 2 x 2 px at 360p (4 x 4 at 720p), steady, the colour `#e0b45c` mixed half the haze toward the horizon colour (about 14%, 18%, 24%). No flicker, no grid. A city shows 20 to 40 across its height; a town one row of about 8 to 12; a harbour a quay line only. **The harbour is the weakest at night:** it is a flat dark shape on dark water, and only its quay line and its crane tops separate it. If Orb wants harbours to read after dark, give the crane tops a warm point 3 x 3 px that the haze leaves alone.
6. **Value falloff (day) of the lit face against the horizon band:** city 33, 29, 24; town 34, 30, 24; harbour 36, 32, 26; ridge 24, 22, 17 (L* difference at 3,000, 4,500, 6,000). Near (no haze) is 35 to 52.
7. **Night:** the same tones darkened 55% toward `#06080f` before the haze; the sky's three bands are `#090d1c`, mid and `#232f55`; stars are 1.6 px squares.

## For Rendering

- A landmark is a set of flat polygons of fixed real size, placed on the planet; haze one step by its ground distance (the table, not a ramp per pixel); no blur, no gradient, no fade as it comes into range, no marker over it (ADR 0010).
- Take its height from World's data, but the shape rules above are the contract: a landmark that is a city must keep several tall verticals and a stepped skyline; a town must stay under the picture's ceiling at 4,500 and keep its pitched roofs.
- Both flash modes: nothing here moves except as the camera swings.

## What I have not seen

Any of this in the game; what heights World gives its cities, towns, harbours and peaks (I used 1,290, 900, 1,050 and 1,500 so the tops show from 4,500); a harbour at night in the world's own light. The haze figures for landmarks (28, 36, 48) are mine; the ground steps are in `docs/art/ground-depth.md`.
