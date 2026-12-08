# tile-fill: feet_check on the steady fill clock; the feet-first rebake held

Rendering, 2026-12-07, after window 9 (main fdc0ed4dc). The EP's brief (big-landing): on big planets, a fighter who lands after a launch should be drawn on the real ground, with the landing's dent. The EP's ruling of 2026-12-06: fix the timing only, put feet_check on the steady fill clock, show the flooded look as it is now and label it. The dry mask waits for World.

Two patches:
- **`tile-fill.patch`** (22 lines, sha1 23152e41): `render/tools/feet_check.gd`, the check on the steady fill clock. **For landing.**
- **`held-feet-first.patch`** (55 lines, sha1 b9a68b12): `render/core/tile_field.gd`, a rebake under a body's feet goes first. **Held, not for landing**: it makes feet_check big fail, for the reasons below.

Both apply on fdc0ed4dc and on HEAD f27e3e6eb, and tile-fill applies together with `boot-by-path`.

## tile-fill: the check on the steady fill clock

`feet_check` sets `RenderTileField.steady_fill` at the start of its run, as a capture does: the tiles fill on the work clock, at play's slice for an ordinary frame (`TILE_FILL_STEADY_US`, 5,000 µs, 40 µs a node).
- On the wall clock, a headless frame is slow, so the fill took play's least slice. The same seed passed on one run and failed on the next: the EP's run of the big check passed (28 over, worst 11.2), and mine failed (41 over, worst 29.1).
- On the work clock, a run reads the same every time, and **the big check passes**: 1,253 standing samples, 33 over 8 units (2.6%, at most 3%), the worst 15.6 (at most 25). Three runs in a row on the parked pair gave the same lines, seed for seed.
- Nothing the player sees changes: it's a check's clock. So there's no side-by-side for it.

**What the big check still sees, within its limit.** Seed 8 alone fails its own line (28 of 105 samples over 8 units, the worst 11.2). Its samples all come from one fighter, launched into a slide that carves a trench below sea level. Two things open the gap, and neither is timing:
- **The tile's resolution.** The finest tile under him is level 2 (128 units between nodes). The trench is narrower than that, so the drawn trench is about 11 units shallower than the sim's at his feet (the tile reads -15.7 to -19.7 where the sim's ground is -26.9 to -28.1). The rebake finishes at tick 417 and changes nothing at his spot.
- **The lift's water branch.** The lift should put him on the drawn ground (`_body_at`: drawn less the sim's). But the sim's ground there (-26.9) is below `WorldWater.SHORE_WET` (-18.75), so the lift takes him as on the water and gives 0. He is drawn at the sim's depth, under the drawn bed.
- **And the dent is drawn flooded.** Any tile with a node below sea level draws the sea's sheet (`water.gdshaderinc`, `TILE_GROUND`). So the dry trench (the sim's `WorldFill` flood is off) is drawn full of water. That's the look as it is now: in the stills below it's the water round his feet.

## The held patch: a rebake under a body's feet goes first

**What it does** (`RenderTileField._feet_first`, from `fill`):
- When a new mark (a slide's trench, a crater) reaches tiles already drawn, they queue to be baked again, first in, first out, and a rebake starts only when no other job is running.
- With the patch, each frame a rebake is waiting or running, the queued tiles at the point of each body on the ground (within `BOWL_FEET_LIFT`) go to the queue's head, finest first.
- A job that isn't one of them gives way: a rebake goes back to the queue's head, after them; a new tile is asked for again.
- While one waits, the fill takes the urgent budget (4,500 µs) whatever the frame's room.

**Where it helps: a slow machine.** On the wall clock with slow frames, the fill gets 750 µs and no urgent budget. That is what the wall-clock runs saw. Emulated on the work clock (slice 750 µs, `frame_room` false), feet_check big, seed 8:
- **Base:** the level 2 rebake under the sliding fighter sits seventh in the queue from tick 397 to past tick 437. He is drawn about 26 units off his ground for over 40 frames: 41 samples over 8, the worst 29.1 (the same numbers as the wall-clock failure).
- **Patch:** that rebake runs first, and the trench is in the tile by tick 410. That gives 30 over 8, the worst 25.5. What's left is the resolution and water-branch gap above.

**Why it's held: on the steady clock it makes the big check fail** (41 over 8 of 1,253 samples, 3.3%; the worst 24.0, against the base's 2.6% and 15.6). All of the difference is seed 5, which goes from 0 over (the worst 0.9) to 8 over (the worst 24.0):
- **It starves another landing.** Fighter 1's slide writes a mark every tick, so his tiles are always first. Fighter 0 lands at tick 1574 on a tile still waiting behind them: it reads +9.3 where the sim has -24.5, and he's drawn 24 units sunk. First in, first out had that tile baked before he got there.
- **It shows the dry-dent question sooner.** Fighter 1's own dent is baked on time, below sea level, and the lift then draws him at the water's level, 8 to 10 units over the bed the check reads. On the base the tile was still the old ground, so the check saw no gap.

Fair ordering would fix the first (a hot tile jumps the queue again only after others have had a turn). Baking only the part of a tile a new mark reaches would make the rebake under his feet cheap enough that nothing waits. The second can't be fixed by timing: drawing the dent on time shows the dry-dent mismatch, so the patch should wait for World's ruling:
- **If a groove below sea level floods** (World's flood-on trial, which waits for Orb's look), the sim puts water there, and the flooded picture and the lift's water branch are right. The check should then read the water's top where the sheet is drawn.
- **If it stays dry**, the lift should read the bed for a dry groove (drawn less the sim's, as on land), and the sheet should leave a dry dent dry (the dry mask).

## Checks

The record is `docs/rendering/runs/fdc0ed4d/tile-fill-boot/readings.txt`. Every run was on scratch trees of fdc0ed4dc, one Godot job per lane, two lanes at most, at below-normal priority, a fresh data folder each.
- **The parked pair** (fdc0ed4dc + `tile-fill` + `boot-by-path`): the EP's render gate set (`docs/ep/gate/render-gates.sh`'s list). Every gate exits 0: the set's 25 Godot runs and `validate.js`, and two more big feet runs. feet_check default: 2,758 samples, 0 over (the worst 2.6); small, split: 245, 0 over (1.0); big, split, three runs: 1,253, 33 over (2.6%), the worst 15.6, the same each time. determinism: final 1a203befc6297267 (seed 12345) and 28cd6c063403176c (seed 4).
- **With the held patch too:** the same set: every gate exits 0 except feet_check big (above). feet_check default and small read the same as the base: 2,758 samples, 0 over; 245 samples, 0 over.

## Look gate

The parked check changes no picture. The held patch's pictures, from web exports of fdc0ed4dc and fdc0ed4dc with the held patch, each with a scratch page word that starts feet_check big's seed 8 match (AI against AI, the big planet, no scene drive; not in either patch). Ticks 381 to 450, 1280x720, Reduce flashing first, then normal:
- **On the emulated slow machine:** 52 of 70 frames differ, from tick 399, in both modes.
  - At tick 425 the base draws the sliding fighter hovering over the old ground, with no contact.
  - The patch draws him down in the dent, with the water's contact ring round his feet.
  - The water there is the flooded look as it is now: the dent is dry in the sim.
- **At play's ordinary slice:** 35 of 70 differ, from tick 406, by a few pixels at the foreground ground's edge: the same tiles arriving a frame apart.
- **Flash:** Tools' analyser on all six clips: PASS. On the slow machine in Reduce flashing, area 1 → 1.5 (the contact ring and splash where the base drew him hovering). Normal mode reads 1.5 on both, and the ordinary slice reads the same on both.
- The stills have fighters in them, so they're git-ignored, in `docs/rendering/img/tile-fill/`: side by side at ticks 410, 420 and 425, and crops of the slide, base above patch.
