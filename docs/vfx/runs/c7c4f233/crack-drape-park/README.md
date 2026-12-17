# crack-drape: crack strips stay on the ground as drawn (behind its own switch, off)

VFX, 16 December 2026, for Orb's playtest item 3 (the pale stretching strips), from Rendering's finding in `docs/rendering/pending/crater-still/README.md`. Files: `render/vfx/crack_mesh.gd`, `crack_view.gd`, `vfx_hub.gd`, `vfx_look.gd` and `tools/effects_check.gd`. No data file and no grant.

## The cause

Rendering was right that the fault is the draping, and the hold under the sight line is only part of it. Measured on Orb's settings (a Pile-On, craters dug under the player, 900 ticks):

1. **A strip is laid once, 2 ticks after its crater, and the ground under it goes on changing.** At the moment it is built the strip sits exactly on the ground (stored height against a fresh read: 0.0 median, 5 to 20 units at worst). Later, with the strip's points unmoved on the planet, the same read differs by up to 310 units. The ground's own tile data changes (finer tiles stream in and are baked again, a later blow digs across the set), and the strip stays where it was. Behind the fighters' line this is the whole fault.
2. **In front of the line the drawn ground is held down 110 to 190 units, even 2 units past the line,** under the camera's sight line, and moves as the camera does. A still strip can't follow that.

## The switch

`VfxLook.CRACK_DRAPE_DEFAULT`, **false**. Off, the game draws exactly what main draws: a set is built once, its lines are let go, strips run up to 30 units in front of the line, nothing is read again (row: "with the switch off a set is built as it always was"). On: everything below. To try it, `?crackdrape=1` on a page or `--crackdrape=1` on the command line, only where the game honours its bypass words (`0` forces it off). The look gate and flash reads below were taken on one build with the switch set by that word.

## What changes (with the switch on)

- **The strips are laid again when the ground under them has moved.** Every visible set has 6 of its points read each frame (the tile's own height, cheap); when one has moved 4 units or more, the set is laid again from the same points on the tile as it is now. After any dig (the sim's count of digs, craters and slides changes), each set in turn has its ground read in full at 5 points, and a set that disagrees is built again. One set a frame at most.
- **Nothing is laid in front of the line.** The part of a crack that ran toward the camera lies just behind the line (at least 2 units), where the ground is drawn as it is. At this grazing angle a few units of depth can't be seen.
- The lines are kept while the set lives (they were thrown away after the first build).

## Sets stay on the planet through a swing (EP brief of 17 December)

Today `crack_view.gd` clears every crack set the moment a swing starts (a set is in the line's coordinates, which turn), and they don't come back: with 7 rest swings a Pile-On run, every web would vanish over and over. With the switch on:

- **Each set remembers its place on the planet:** when built, the sim's frame (a copy), the planet direction of its origin and, there, the directions of the strip's x and z.
- **Each frame, a set that the line has turned away from is placed again by one rigid move:** its origin is found on the line as it is now (the inverse of `tile_field.dir_at`), and its local x and z are turned into the line's by four dot products. The mesh itself is not touched, so it costs nothing a frame (about 40 flops a set). While the line is the one it was built on, nothing changes.
- **The set's own ground reads use the frame it was built on,** so a re-lay still reads the tile under the right planet points after a turn. A full read after a dig (which needs the strip's rows) is skipped once the line has turned.
- **Nothing is drawn in front of the fighters' line** (`clip_front` in `crack.gdshader`, on only with the switch): a set that a turn carries across it ends there, because the ground in front is held down by far more than a strip can follow. Rendering's hold include would let them go on; it was not needed here.
- The clear on a swing stays as it is with the switch off.

Checked on a made-up line turned 40 degrees: a planet point reads back to the same point on the turned line (0.000 units off), and points 100 to 200 units from a set's origin land where the turn puts them (0.03 units off at most). `determinism --intro --seeds=12345,4,2 --ticks=900` passes on the stack.

**Look gate across a rest swing**, `docs/vfx/img/crack-drape/rest-swing-pairs.png` (git-ignored: fighters): Encounter's rest swing switched on in a scratch copy (`rest.swing.enabled` true in `data/fight/horde.json`; it is already on main, off), the first rest swing of the capture hook's Pile-On scene (seed 12345, Orb's settings, Reduce flashing on), 960x540, the same build with `?crackdrape=0` on the left and `=1` on the right; ticks 1971 (before), 2051 and 2131 (during), 2211 (after). **Off:** the thin brown crack lines on the cliff are there before the swing and gone from its first tick, and never come back. **On:** they are on the cliff face before, during and after the turn, and a few green ones show at the right of the last picture. The picture on the right of the last row has the crack lines lying on the cliff by the fighter, where on the left there are none.

**Flash across that swing** (300 ticks from tick 1951, same build, switch off then on, full size / half size, general): reduced 0.5 / 1 then 0.5 / 0.5; normal 0.5 / 0.5 then 0.5 / 0.5. All pass.

## Measured

Orb's settings, seeds 1 and 4, 900 ticks, the pad's own fight plus 3 craters dug every 150 ticks, headless (script side), one view call a frame. The ground as drawn at a point is Rendering's twin: the tile's height plus the drawn bowls, held under the sight line in front.

| | Today | This park |
| :-- | --: | --: |
| Worst point each frame, off the drawn ground (px), median | 14.8 / 36.7 | **1.3 / 1.6** |
| ... 99 in 100 | 57 / 114 | **10.7 / 15.5** |
| Points more than 8 px off, behind the line | 27% / 23% | **0.1% / 0.1%** |
| Points in front of the line | 7,474 / 30,256, 9 to 11% over 8 px | none |
| Worst point's move a frame (px), median | 0.06 / 0.22 | 0.00 / 0.00 |
| ... 99 in 100 | 3.4 / 8.1 | 8.9 / 16.7 |
| ... worst | 45 / 65 | 45 / 65 |
| Whole VFX layer update (ms), median | 0.44 / 0.45 | 0.67 / 0.73 |
| ... 99 in 100 | 2.4 / 3.0 | 8.2 / 8.8 |
| Re-lays and rebuilds in 900 ticks (8 / 13 sets) | 0 | 68 / 83, 1 to 2 ms each; a rebuild after a dig is about 5 ms |

**What went up, and why.** The worst point's move rises at 99 in 100 because the strip now follows the ground: when the ground jumps (a bowl opening moves it 100 to 270 units in a tick), the strip catches up a frame later. The jump itself is the ground's and was there before; before, the strip just stayed behind it. The worst move of all (45 and 65 px) is the same ground jump, unchanged.

**Easing the catch-up over 4 frames was tried and not kept** (also for the rebuild after a dig): the 99-in-100 move came out 8.9 / 12.6 (seed 4 better, seed 1 the same), but the gap's 99-in-100 rose to 21 / 29 px, because strips now trail the ground for 4 frames. Snapping is closer to the ground.

**Cost.** The layer's frame goes up by about a quarter of a millisecond on average and by about 5 ms in the 1 frame in 100 that rebuilds a set after a dig. That is a rebuild of one set; nothing else is moved. Timed headless, below normal priority, on a busy PC: take the figures as ratios.

## Checks

`effects_check` with 10 new rows (1406 ok in Orb's settings, 0 failed, 0 script errors); stacked after `dash-trails` 1424 ok in main's settings. `hash_check`, `after_check`, `determinism`, `drawn_place_check`, `capsule_check`, `match_recorder_check`, `tile_check` and `ground_check` pass on the stack. The tile path of a re-lay is measured, not covered by a row (effects_check has no tile ground).

## Apply

`apply.patch` on main alone, or `apply-after-dash-trails.patch` after `dash-trails` (both touch `vfx_hub.gd` and `effects_check.gd`). Six files, including `render/vfx/shaders/crack.gdshader`. Checked on HEAD and on the trail tree; not applied.

## Look gate (switch off against on)

`docs/vfx/img/crack-drape/` (git-ignored: fighters), the same build, `?crackdrape=0` on the left, `=1` on the right, scripted Pile-On, Reduce flashing on:

- `towers-orb-angle.png`: a night street (planet 3, ticks 1381 and 1441). **Off:** tangled dark green strips across the ground, some standing up off it, close to what Orb's two screenshots show. **On:** the same cracks fewer and flatter, lying on the ground.
- `night-slope.png`: the night hillside (planet 7, ticks 1175 and 1245), a grey slope like Orb's. **Off:** no strips visible (they lie under the ground that rose, or off to the side). **On:** long dark green lines run down the slope.

**What this says, plainly.** Orb's own screenshots (read, not copied) show the same dark green strips standing up off a grey slope and stretching as the camera moves, so Orb has seen them, in the off state. This park lays them on the ground; it does not change what they look like: Art's plains crack colour is a dark green and the strips are long thin lines, and on a grey slope they read as grass or vines, as the EP said. Whether the strips should exist at all is a question for the stand-in and Art (the ground plan draws cracks in the ground's own pixels). **Orb's exact place is not reproducible here** (their planet and spot are unknown): the camera, the night sky and the grey slope are Orb's kind, not the same crater.

## Flash (night)

960x540, one capture at a time, planet 7 night, the town clip (`pileon-town-night-1p`'s words), 1500 ticks, same build with the switch off and on. Full size / half size (general, area-15%):

| | Switch off | Switch on |
| :-- | :-- | :-- |
| Normal | 2 / 2 and 1 / 2 | 2 / 2 and 2 / **3** |
| Reduce flashing | 1 / 1 and 1 / 2 | 1 / 1 and 1 / 2 |

All pass. One half-size reading, normal mode with the switch on, has the area reading at 3, which is the most that reading allows; off, it is 2. The noon clips of the earlier read (before the switch) were 1.5 against 1.5. The street clip (planet 3, night, reduce flashing): 2 / 2 off and on.
