# w9b-feet-fix: a body's own column carries his own lift

Rendering, 2026-12-07, for window 9b. The EP's urgent brief: feet_check at the default size fails on the 9b tree. This is a fix, not a pin: the sample is a real fault, a frame a player could see.

`w9b-feet-fix.patch` (41 lines, sha1 71ad75e5) applies on land-w9b 406ce591f and on HEAD f27e3e6eb. 0 CRLF. It touches one file, `render/core/tile_field.gd` (`_bodies_off` and `_body_at`), and is presentation only: it reads the sim and writes nothing to it.

## The sample

On the 9b tree, feet_check at the default size fails on all ten seeds, with one sample each, always 30.4. It's the same frame every time, because the default fight opens at the same place whatever the seed:
- **Tick 24, fighter 0 (`S.fighters[0]`, the one standing), x 76,768.1 (column 2399), at the new opening** (World's opening band: touchClear 2400, reach 3100).
- The fighter stands on a steep mountainside. The sim's ground is 3,495.1 at column 2399 and 3,517.0 at 2400: 22 units in one 32-unit column.
- The finest tile there is level 2, which draws the ground there at 3,445.3, 50 units under the sim's. The lift closes that: at the fighter's own place it is -49.9 (drawn less the sim's), so the feet are drawn on the drawn slope.
- But at tick 24 column 2399's entry in the lift's table held -19.5, with a ground of 3,519.1. Those are fighter 1's values: fighter 1 is in column 2400, 0.145 of the way across, so column 2399 is the nearest neighbour, and is 255 units up, landing.
- `_bodies_off` wrote each body's own column and his nearest neighbour, body by body. So fighter 1's neighbour claim overwrote fighter 0's own column, and fighter 0 was drawn with fighter 1's lift, 30.4 units over the drawn slope, for that one frame.
- Seed 4 had three more samples of the same kind (ticks 161 to 163, 11.0 over). The fix clears those too.
- On the old opening the pair touch down on flatter ground, so the overwrite moved nothing measurable. That's why plain main passes, and World found the same with the opening band alone.

## What the patch does

**Own columns beat neighbour claims.** `_bodies_off` writes every body's neighbour column first, then every body's own column. So a column a body stands in carries his lift, never another's whose neighbour it is. Two bodies in the same column are as before: the later one's.

A first cut also had airborne bodies (`TILE_LIFT_TO` or more over the ground) claim no column. It fixed the sample too, but it moved the shadow under an airborne body on a steep slope by about 8 pixels from tick 8, because his own column then took the column middle's read instead of his own place's. So it was taken out. It is in the record (run 1).

## Checks

The record is `docs/rendering/runs/406ce591/w9b-feet-fix/readings.txt`. Every run was on a scratch tree of land-w9b 406ce591f, one Godot job at a time (2 processes), at below-normal priority, with a fresh data folder.

**The patch (rule 2 alone):**
- feet_check, default: 2,086 standing samples, 0 over 8 units, the worst 1.0. The base read 13 over, the worst 30.4.
- feet_check, small, split: 3,725 samples, 0 over, the worst 1.7.
- feet_check, big, split: 1,628 samples, 0 over, the worst 1.3.
- `determinism.gd`, plain and `--intro`: passed. The finals are b9bfbd75c710e0c8 (seed 12345) and b113a1c138ec1805 (seed 4), the same as the base's.
- The rest of the EP's render gate set was still running on this cut when it was reported; the record has it as it stands.

**The first cut (rules 1 and 2):** the EP's whole render gate set passed: its 25 Godot runs and `validate.js`, `horde_draw_check` (69,588 checks, 0 failed) included. The feet numbers and finals were the same as above.

**The golden doesn't move.** The patch is render code, and Simulation's golden (0db715f4) runs the sim alone, which never reads it. Render's own `determinism.gd` gives the same finals with and without it.

## Look gate

Web exports of the 9b tree with and without the patch, each with a scratch-only hook (not in the patch) that plays feet_check's own match (AI against AI, no scene drive, match seed 1). Ticks 1 to 40, 1280x720, Reduce flashing first, then normal.
- **One frame of 40 differs, tick 24, in both modes**, by 10,466 pixels (Reduce flashing) and 10,485 (normal). Every other frame is identical.
- At tick 24 the base draws the standing fighter 30 units up off the slope, over the fighter's own shadow. The patch draws the fighter on it. Ticks 23 and 25 are the same in both, so the base's picture was a one-frame jump up.
- The stills have fighters in them, so they're git-ignored, in `docs/rendering/img/w9b-feet-fix/`: side by side at tick 24 in both modes, and 4x crops of each pane, base above the patch.
- Flash: Tools' analyser can't read it. It needs more than 61 frames and counts no change in its first 60 (its warm-up), and the only frame that differs is the match's tick 24. The difference is one body moved down about 7 pixels for one frame, which removes a one-frame jump. Every other frame is identical.

## water_tile_check (Animation's, not in CI): not this patch, and not the water branch's fault

**Not this patch.** On the 9b tree, water_tile_check reads the same, line for line, with and without the patch: `dry` fails 2 places over 6 (the worst 9.3), and `wade` fails 1 place out of range. Its 240 places are 640 units apart, so every one is on a column's edge. The check's feet take the lift from the column table, which is read at each column's middle.
- **wade, x 1,920** (out of range: the feet 19.7 over the drawn water). The sim's ground is +19.7, dry land, but the tile draws a shore cliff down to -37.1 there, so it draws water. The column's middle reads no lift, and the feet stay on the sim's ground over the drawn water. This is the tile and the sim parting at a steep shore, on a column's edge. It is not the water branch: the sim's ground is above `SHORE_WET`.
- **dry, x 21,120** (the feet 9.3 over the drawn ground) **and x 137,600** (7.6 under). The same column-middle read on steep ground at a column's edge.
- **The water branch (`SHORE_WET`) shows only in wade places that pass.** Where the sim's ground is below -18.75 (x 10,880 at -36.9; x 40,320 at -19.0; x 115,840, 118,400 and 136,960 at -30.7 to -33.7), the lift is 0 and the feet stand at the sim's depth, under the drawn water by up to 36.9: inside the wade rule's 75. They are the dry-dent question that waits for World's ruling (`docs/rendering/pending/tile-fill/README.md`, the held patch).
