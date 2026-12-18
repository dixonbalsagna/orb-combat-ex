# Skylines that read at distance: Art's targets (Art, 2026-12-18; revised the same day for World's measurement)

Brief: the EP's. The landmarks the course turns toward should read as a new backdrop from 3,000 to 6,000 units away (docs/design/rulings-2026-12-15.md section 9; docs/ep/proposals/ground-speed-view-2026-12-16.md, "The course turns during the fight"). Sheets: `art/concepts/skylines/` (`city`, `town`, `harbour`, `ridge`; each .svg with a .png beside it; `gen.mjs` rebuilds; `numbers.json`). Each sheet has three rows: day on a small planet, day on a medium planet, night on a small planet, each at 3,000, 4,500 and 6,000 units, flat colour, hard edges, with the haze below. Landscape only. Rendered and read through the guarded launcher.

**What changed on 18 December.** World measured these targets against the game (`docs/world/skyline-heights.md`) and found two things I had wrong: the heights, and the ceiling (I assumed a flat ground and a level camera). The sheets are redrawn to World's figures, which I take as given. My own quick geometry does not reproduce them (it depends on whether a distance is measured from the camera or from the fight, and on the planet's radius), so they are World's, and Rendering's view stills are the arbiter.

## The ceiling: how much of a landmark the picture holds

The frame's top edge clears this many units over a landmark's foot (World, with the game's lens: 1,400 back, 105 up, pitch -6 degrees, 30 degrees tall, and the planet's curve):

| Landmark at | Small planet | Medium planet |
|---|---|---|
| 3,000 | 1,540 | 1,200 |
| 4,500 | 2,370 | 1,750 |
| 6,000 | 3,380 | 2,400 |

100 units of height are **22, 15 and 11 px at 3,000, 4,500 and 6,000** (360p; double at 720p), the same at any planet size. The foot sits ceiling x scale px down the picture: **345, 354 and 379 px on a small planet** (so the foot is at or past the bottom edge at 6,000, with the lowest ~170 units out of the picture), 269, 261 and 269 px on a medium one. So on a small planet a far landmark does not stand on a visible ground line; it rises from the bottom of the picture into sky. On medium it stands on a ground line a little below the middle.

## What World's heights do to each landmark (sheets as drawn)

| Landmark | Game height | Shown (small / medium) at 3,000 / 4,500 / 6,000 | Reads as |
|---|---|---|---|
| **City**, mass of towers | about 2,600 (towers 1,000 to 2,700) | top cropped at 3,000 and 4,500 on both; whole at 6,000 on small, nearly whole on medium | Many vertical shafts, lit windows at night |
| City, spires | 3,900 to 4,875 | 39 / 61 / 86% (small), 31 / 45 / 61% (medium) of a 3,900 spire | Cropped everywhere on medium, and at 3,000 and 4,500 on small |
| **Town**, hall | 675 | whole everywhere | A low row of pitched roofs, one hall |
| Town, chimney (look-only) | 900 | whole everywhere | The one thin spike |
| **Peak** | 1,500 least, median 2,450 (small) or 3,300 (medium), up to 7,600 or 9,400 | 47 / 72 / 100% of a 3,300 peak (small), 36 / 53 / 73% (medium) | A sloping edge; at 3,000 a mountainside |
| **Harbour** | no such kind on planet worlds | | see below |

**Is a tall city a problem (cropped)? No, it is fine, and better than my 1,300.** A city is the one landmark whose signature is height and verticality, and a tall mass cropped by the frame still reads as a wall of towers: a recognisable thing a hill or a town can't be confused with. What it needs, because the roofline is gone at 3,000 and 4,500, is that the verticals stay apart: neighbouring towers differ in tone by a step (the sheets alternate 7% toward white), gaps between tall towers show sky where the layout gives them, and the night points run the full height. **Do not cut the towers to fit the picture.** Only the spire is cropped at most distances, and the far end (6,000 on small) shows 86% of it, tip included enough to read.

**Design consequences of the redraw (what I could not see before):**
1. **Far landmarks sit low in the picture on a small planet.** The town at 6,000 is a small shape at the bottom edge with only its chimney clear of the foreground. That is the area the fight, the HUD and the ground band fill. If the picture's bottom is busy there, a small far landmark disappears however well it is drawn. That is a Rendering and Camera question for their stills; I have not seen it in the game.
2. **The ground line is not at the horizon.** The sheets no longer draw ground bands behind the landmark; below the foot there is flat ground in the landmark's haze step, or nothing.
3. **Peaks are tall enough to fill the picture at 3,000.** That is correct: a ridge at 3,000 is a mountainside. Its recognition is the sloping edge and the pale cap, which show from 4,500.

## What makes each one different from the others (unchanged by outline, redrawn at game heights)

| | Silhouette | Day tones (lit / shade / roof) | Night |
|---|---|---|---|
| **City** | Many flat-topped verticals of different heights, two stepped towers, spires, a clock tower | \`#586078\` \`#363c52\` \`#2a2e40\` | Many warm points up the whole height |
| **Town** | A low row of pitched roofs, one hall with a broad roof, one thin chimney | \`#6a5a58\` \`#463c44\` \`#33303e\` | One low row of warm points |
| **Peak or ridge** | No verticals; three or four peaks of different heights, one sloping edge, a pale cap each | \`#867f72\` \`#4a463e\`, cap \`#e6eef2\` | None; the caps (\`#8fa0b8\`) and stars |
| Harbour | Long low sheds, three cranes, thin masts, a sea band | \`#4e5666\` \`#323846\` \`#262b38\` | A quay line and crane-top points |

Tell them apart by outline first, tone second. Shut your eyes to the colour: the city is the busiest, the town is low with a spike, the ridge has no vertical edge.

## Numbers for Rendering (the ones that stand)

1. **Haze for a landmark: one flat step for the whole of it,** by the ground distance of its foot (the ruling in \`docs/art/ground-depth.md\`): **28% at 3,000, 36% at 4,500, 48% at 6,000** toward the sky's horizon colour. Never lighter than the ground step at its base.
2. **The haze may take away at most half of the near value contrast, and the lit face must stay at least 15 L* from the sky behind it.** Against the horizon band (L* 88): lit face 17 to 26 at 6,000 (24 to 36 at 3,000); shade face 29 to 31. The ridge is the weakest (lit 17 at 6,000): do not give it more than 50% haze.
3. **The least a part may be and still be seen: 2 px wide at 360p** (4 at 720p): 9, 13 and 18 units at 3,000, 4,500 and 6,000. Masts are 26 units, chimneys 60, towers 100 to 180. Thicken anything thinner that the shape depends on.
4. **The least height that can still be a landmark at the far end:** 100 units are 11 px at 6,000. A town hall of 675 is 76 px if whole; its chimney spike (900) is 101 px. A landmark under about 700 units tall has no spike or spire to read by and should not be asked to read at 6,000.
5. **Adjacent buildings of a city or a town differ by a tone step** (7% toward white on every other building) so cropped verticals and the row of houses stay separate.
6. **Night points:** 2 x 2 px at 360p (4 x 4 at 720p), steady, \`#e0b45c\` mixed half the haze toward the horizon colour (about 14%, 18%, 24%); no flicker, no grid. A city shows 20 to 40 across its height; a town one row of 8 to 12; a harbour a quay line only.
7. **Night:** the same tones darkened 55% toward \`#06080f\` before the haze.

## The EP's two questions

**World's proposal: leave city and peak sim heights alone, add look-only spikes drawn by Rendering. Do I want them?**
- **Cities and peaks: leave the heights alone. Yes.** My 1,300 was a flat-view number. Cropped tall cities read; cutting them would also move six golden rows and the feel of a fight in a city for no look gain.
- **The town chimney at 900: yes, as a look-only spike.** The hall alone is 675 (76 px at 6,000) and a row of low roofs is the weakest silhouette at the far end; the chimney is the one thing that gives a town a vertical, and the town is the landmark most likely to fade. Seed it from the place id; the data goes in Rendering's own file, not \`landmarks.json\`. Raising the hall to 12 body heights would also work but moves the goldens; the look-only way is cheaper.
- **Cranes on coastal towns (a look-only harbour): not now.** A harbour needs World's \`coastal\` read and a sea band, for a kind no planet gives. Park it until Orb asks for harbours; the harbour sheet stays as the target if he does.
- **One limit World named is the safe way round:** the aim may call a landmark hidden when only its look-only spike shows. That is fine.

## What I have not seen

Any of this in the game; the town and the far-landmark foot against the real bottom of the picture (design consequence 1); World's ceilings drawn by the game's own lens (I took them as given); how often the curve hides a landmark's foot. The haze figures for landmarks (28, 36, 48) are mine.
