# brawl-budget (Rendering, 2026-12-12): a brawl reads only the ground that changed, and each shadow once

The two changes proposed in `docs/rendering/runs/c404cde05/brawl-budget/README.md`. Both are Rendering's own files. No sim file is touched.

| Patch | sha1 | Files |
| :--- | :--- | :--- |
| `ground-changed-only.patch` (change 1) | `f48e9106` | `render/core/` (`tile_field.gd`, `tile_ground.gd`, `line_marks.gd`, `look.gd`), `render/tools/rebake_reach_check.gd` (new), `fore_line_check.gd` (staging) |
| `shadow-once.patch` (change 2) | `ad53db07` | `render/core/pane_world.gd`, `render/tools/shadow_share_check.gd` (new) |

They apply to main at `7f6ee8df1`, alone or together, in either order. Performance's `prepare.mjs --patch` takes them as they are, at `c404cde05` too (I ran its scenes with both).

## What changes

1. **Ground.** A tile baked again after a mark reads only the points a new mark reaches. A tile that comes out the same isn't stored. The table that stands things on the ground (keep-off) reads again only the columns on ground that changed, and each body's ground once a frame.
2. **Shadows.** The first view to draw a body reads the ground under his shadow. The second view takes that answer.

Same fight, three minutes, two players, all trial rows on:

| A frame | Main | With the patch |
| :--- | ---: | ---: |
| Ground fill, ms on the work clock | 1.59 | 1.21 |
| Frames with a large fill slice | 23.1% | 18.0% |
| Frames with no fill work | 11.8% | 34.7% |
| Keep-off reads (columns and bodies) | 36.1 | 14.9 |
| The second view's shadow reads | as many as the first's | 0 |

**Forecast: 16.2% of frames over 16.7 ms to about 8%** (change 1 alone about 10%, change 2 alone about 12%). It is arithmetic on Performance's quiet frames, not a measurement. It is worse than my proposal's 6 to 8% because part of the saving goes into showing marks sooner.

## The 13 untraced points

All 28 are traced, none unexplained. In each case a newer mark landed while the tile was being baked and really does reach the point (a crater inside its reach, a trench inside its half width). That mark asks for its own re-bake.

## The picture

Same-tick web captures of the two-player scene, 1,500 ticks, 1280 by 720, Orb's next build's switches, Reduce flashing on and off.

| | Identical frames, reduced / normal | Worst frame |
| :--- | ---: | :--- |
| Change 2 | **1,500 / 1,499** | one pixel by 1 of 255, and there it is main's capture that is odd: both patches agree |
| Change 1 | **1,234 / 1,233** | 62,239 of 921,600 pixels (tick 1334) |

**Change 1 is not identical: it shows finished ground at a different moment, mostly sooner.** At tick 1331 it already has the crater main draws at 1335 to 1338, and a felled body lies on the ground where main still has him in the air. Then the pictures match again.

How long a new mark takes to show on a tile, over the three-minute fight:

| Frames | Mean | Median | 95 in 100 within | Longest |
| :--- | ---: | ---: | ---: | ---: |
| Main | 183 | 95 | 674 | 1,076 |
| Change 1 | 74 | 17 | 322 | 447 |

**Not everything is sooner.** Of the same marks on the same tiles, 2,062 show sooner, 449 at the same time and 292 later (half of those by 61 frames or less, 296 at worst). The order of the queue is main's. A mark that lands on a tile just being baked goes to the back of it, and main, running further behind, sometimes caught both at once.

**New ground:** of 259 tiles that first came in play, 242 come sooner, 9 the same and 8 later. The latest is 109 frames late and 7,500 units from the camera. One fine tile 3,700 units away never came, where main baked it. In both cases all the nearer ground was already done, so the fill had gone back to its ordinary pace.

**Verdict: land it.** Ground pops less than on main and nothing near the fight comes late. Stills, git-ignored because they show fighters: `docs/rendering/img/brawl-ground/`.

**Flash:** main, change 1 and change 2 read the same in both modes, 4.5 (the limit is 3, so all three FAIL). See "For the EP".

### Can the two views disagree about a shadow?

No. Both draw from one ground and one set of tiles: the second view's are the first's own objects, and it never fills or changes them. So a tile can't be baked in one view and missing in the other, on the frame a split opens either. What can differ is how finely each view draws a place, as today; the shadow never depended on that. The answer is still taken only if the body's place, the tick, the marks, the tiles stored and the ground object are all the same. Otherwise the view reads for itself.

## Two faults found on the way

- **In my first version, missing tiles could stay missing.** Views ask for missing tiles again when a tile is stored, and a re-bake that changes nothing no longer stores one. `fore_line_check` failed and led me to it. Such a re-bake now has the views look again, and the new check has a row for it.
- **Main misses a rollback that swaps marks at the same count.** Its re-bake only notices a store that got shorter (read from its code; I didn't stage it on main). Change 1 compares the records themselves, as the line marks do.

`fore_line_check`'s staging has two new lines: its far-off rows relied on a needless tile store to have the line read where the camera stands. It passes on main with them too.

## The checks

**`rebake_reach_check.gd`** (26 rows, about 100 s). Every tile near the marks is baked whole again and compared bit for bit, height and water:

- ten kinds of mark: crater, flooded crater, one superseded by a smaller, merged mark, scorch, trench, trench and scar with a lip, heap, crack;
- each under the fight, at a corner where tiles of every level meet, and at an edge of the planet's cube;
- a rollback to the same count and to fewer;
- marks landing in a re-bake, in a tile's first bake, and on a tile set aside.

`--negative-control` takes each mark's reach two fifths short: every kind that moves ground fails by itself (the tiles are made right before each).

**`shadow_share_check.gd`** (4 rows, about 65 s). 9,923 shadows on 1,500 frames, the second view opening twice: each is exactly the view's own read, including the frames where a mark lands or a tile is stored. Its control fails.

Each part broken on purpose in a copy:

| Broken | Rows that fail |
| :--- | ---: |
| Columns on a re-baked tile not read again | 3 |
| A mark's columns where no fine tile is | 1 |
| Marks that land in a first bake not asked | 1 |
| The rim rule at the cube's edge | 12 |
| The table after the line comes to rest | 1 |
| Views not asked to look again | 1 |

## Gates

Each patch alone, on main at `a7f202259`: 33 of 33 clean (the 28 render gate runs, its own check, `fore_line_check`, `pile_calm_check`, validate, golden the same). Both together: both new checks, `feet_check`, `drawn_check`, `pane_check` and `horde_draw_check` clean. Content screen: 0 hits.

## For the EP

1. **Two lines for `docs/ep/gate/render-gates.sh`:** `rebake_reach_check` and `shadow_share_check`.
2. **This two-player scene fails the flash check on main**, in both modes, with every trial row on: 4.5 against 3, worst at ticks 1180 to 1290. In the stills nothing blinks; the camera drifts and zooms over pale houses against a night sky. That is my reading from stills, not confirmed with the motion tool.
3. **Village ground draws in city colours on main.** The name is asked of the planet's field, which has no villages, once the first tick has run. On the start ground only 69 points are painted as village, and one crater turns 40 of them to city. Change 1 stops the crater doing that. The rest is a separate change of look, not made here.

## Limits

One planet and one fight for the counts, headless. The work clock prices a point at 40 us; Performance's runs put it at about 50.
