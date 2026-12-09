# w10-fair-rebake: on a slow machine a fresh groove shows at once, and no queued rebake is starved

Rendering, 2026-12-09, for window 10. The EP's brief: on a slow machine (the fill's least slice, 750 µs, and no frame room), the feet stay on the drawn ground on a big planet. The tiles under or near a fighter are baked again first, none is starved, and the bound on any queued tile's wait is stated. The EP's amendment: if main never fails feet_check on the slow emulation, the acceptance is how long a fresh trench takes to show there, main against the fix, with a look gate on that moment. Part rebake equals whole rebake, node for node, is a hard row. Golden-neutral.

`w10-fair-rebake.patch` (584 lines, sha1 e6892e93c4bebe3c15c8313b4e0fb3488e0cc7ba) applies on main b2f45a591. It has 0 CRLF. It touches four files:
- `render/core/look.gd`: 3 constants;
- `render/core/tile_ground.gd`: the slow switch, 2 lines;
- `render/core/tile_field.gd`: the fill order, part rebakes, the marks' footprint;
- `render/tools/feet_check.gd`: `--slow` and a per-seed line.

It is presentation only: it reads the sim and writes nothing to it.

## Main on a slow machine

A whole tile is 784 nodes at 40 µs each on the work clock, 31,360 µs. At play's least slice (750 µs) that's about 42 frames a tile. On main, a new mark asks every resident tile it reaches to be baked again, whole, first come first served, before any new tile.
- **Main doesn't fail feet_check on the slow emulation.** I tried every size (default, small split, big split), three openings (shipped, window 9's, the old one) and big seeds 11 to 40. Only seed 39 reads 17.3, under the bar of 25, and the fix reads the same there.
- So the feet stay on the ground, and the cost shows as time: a fresh groove shows late. A trench is drawn on the old, uncut ground until every tile it reached has been baked again.
- The acceptance is that time (below).

**How long a fresh mark takes to show.** Each figure counts the frames from the mark's ask until every stored tile it reached has stored a job begun at or after the ask. The probe variants `tf-baseL` and `tf-fixL` are in the record. All runs are 10 seeds each.

| feet_check | marks | main: mean, worst (frames) | the fix: mean, worst |
|---|---|---|---|
| big split, slow | 7 trenches | 132.7, 205 | **1.7, 2** |
| | 44 scorches | 165.2, 334 (33 shown; 11 still not shown when the match ended) | **35.0, 70** (all 44 shown) |
| | 29 craters | 49.2, 241 | **7.0, 70** |
| default, slow | 17 trenches | 94.9, 115 | **2.2, 3** |
| | 13 scorches | 116.3, 167 | **13.8, 18** |
| | 27 craters | 32.5, 143 | **6.6, 75** |
| big split, steady clock | 7 trenches | 12.9, 14 | **0.0, 0** |
| | 44 scorches | 82.8, 153 | **31.4, 59** |
| | 29 craters | 10.8, 68 | **3.0, 22** |

- Seed 8, big, slow, the trench at tick 346 (the EP's): main 205 frames, the fix 2.
- The fix's worst cases are far marks waiting out their leave (up to 60 frames) behind the rebakes due before them. That is by design: the ground near the fighters comes first.
- The count is every tile a mark reached, in both panes and at every level. In view the gap can be smaller: seed 8's trench at tick 346 is drawn under the fighter in main's frames within a frame of the fix's. The difference a player sees in that clip is older ground (Look gate, below).

## What the patch does

**1. Only the nodes a mark reaches are baked again.** Each mark asks, on each tile it reaches, for the rect of nodes its reach covers, plus one node each way. Several marks on one tile join into one rect. The rest of the tile stays as stored. A rebake now reads 126 nodes on average, against 784 whole (1,337 rebakes over the six verify runs; 62 to 179 by size and clock).

**2. The one due first goes first.** A rebake is due at its first ask plus a leave:
- 0 frames when the rect is within 400 units of a body (TILE_REBAKE_NEAR): the ground under a fighter or a step off it is baked at once;
- rising linearly to 60 frames (TILE_REBAKE_WAIT) at 6,000 units (TILE_REBAKE_FAR) and past.

The leave is measured every frame, so a rebake a fighter walks towards falls due sooner.
- Of the rebakes waiting, the one due first begins first. Between two due on the same frame, the finer tile goes first (the one drawn under the feet), then the first asked.
- A due rebake sets aside a job that isn't due (one slot). The job set aside goes on where it stopped, before any rebake that isn't due yet. A due job is never set aside.

**3. The bound on a queued rebake's wait.** A rebake asked at frame A is due at D, no later than A + 60. From D on, it is begun as soon as two things are done:
- the rebakes due before it (or with it, and finer);
- the job running, if that job was itself due.

Nothing asked after D can be due before it, so the set ahead of it is closed at D, and every job in it is at most one tile's nodes. So no rebake is starved. Its wait is at most its leave (0 to 60 frames) plus the work queued ahead of it at its due frame. Measured with the fix's own feet_check (10 seeds each, every rebake begun before the match ended):

| feet_check | longest wait, ask to begin | most past its due |
|---|---|---|
| default | 13 frames | 2 |
| default, slow | 74 | 9 |
| big split | 57 | 46 |
| big split, slow | 67 | 63 |
| small split | 68 | 60 |
| small split, slow | 154 | 140 |

The long ones are far tiles queued behind a beam's worth of due rebakes. On a small planet, a mark reaches more fine tiles. Small, slow's 140 frames past due is 2.3 seconds of a slow machine's frames, and the feet there read 0 over 8 units, the worst 1.2.

**4. The footprint is the store's own reach.** Part = whole held only after five fixes to which tiles and nodes a mark asks for. Four of them are faults main has too: the lip, superseded records, a mark landing mid-bake, and the sampling. There they were hidden, because main bakes whole tiles and the next whole rebake of a tile heals what an earlier one missed.
- **A groove's lip.** A trench's or a scar's lip reaches 1.6 half widths from its line (`WorldStore._lip`), but the reach was 1 half width.
- **Superseded records.** A record that supersedes another (`O_SUP`) takes the old one's ground away, so the old record's footprint is asked again too.
- **A mark that lands on a tile still being baked for the first time.** That tile isn't stored yet, so it couldn't be asked, and its early nodes stayed stale. Now the job keeps the mark's rect and asks it once the tile is stored.
- **A part goes into the tile as stored now**, so a rebake stored while a part waited (set aside) isn't undone. A job of the same tile set aside is folded into the rebake that comes before it.
- **The footprint's sampling.** Main picked tiles by points every `0.5 x 38400 / n` units, which is half a tile only at the default size. On a small planet it skipped level 4 tiles inside a crater's reach. Now the points are a quarter of that level's tile apart. They reach a cell and a half past the reach, because a tile's rim nodes lie a cell past its edge.
- Also: a heap's and a merged bowl's reach, which nothing makes yet.

**5. `feet_check --slow`.** The slow machine on the work clock: play's least slice (TILE_FILL_US) and no frame room. Each seed's line adds the tiles baked again, their nodes, and the longest wait (asked to begun, and past its due).

## Part = whole, node for node (the hard row)

The probe variant (`var/tf-ver.gd` in the record, not in the patch) checks every part rebake as it's stored. It reads again every node outside the rect, the way a whole rebake would now, and compares the height, the palette id, the water depth and the tile's wet flag. A part is skipped only if a mark came while it was baking, because then it is asked again anyway.

| feet_check (10 seeds) | parts checked (skipped) | nodes outside read again | off: heights, ids, water, wet flag | largest height difference |
|---|---|---|---|---|
| big split, slow | 137 (8) | 95,146 | 0, 0, 0, 0 | 0.0001 |
| default, slow | 142 (12) | 102,075 | 0, 0, 0, 0 | 0.0001 |
| small split, slow | 185 (25) | 127,549 | 0, 0, 0, 0 | 0.0001 |
| small split, steady | 342 (28) | 221,448 | 0, 0, 0, 0 | 0.0001 |
| big split, steady | 223 (13) | 143,406 | 0, 0, 0, 0 | 0.0001 |
| default, steady | 193 (1) | 138,976 | 0, 0, 0, 0 | 0.0002 |

- 1,222 parts and 828,600 nodes outside the rects were read again, and every one is the same as stored.
- A height counts as off past 0.001 units. The largest difference anywhere is 0.0002, which is float32 storage: the tile holds heights as float32, the fresh read is float64, and at heights in the thousands a float32 step is about 0.0002.
- The first verify (before the five footprint fixes) found nodes off on four seeds: default slow, seeds 2 and 8 (up to 21.8 units); small steady, seeds 3 and 7 (694 nodes, up to 50.6).
- The debug variant (`mkdbg.py`) printed each off node with the store's reading there. That's how each fault was found:
  - a scorch's groove on a tile's rim row;
  - a crater's level floor over a tile the sampling skipped (crater 11, radius 679, never asked for tile 262435).
- Feet on the same runs: 0 samples over 8 units everywhere, the worst 1.0 to 1.7, the same as main.

## Frame cost on the slow emulation

**Not met as a strict row: the fix's fill per frame is a few percent dearer on some seeds.** The fill's own machinery adds 3 to 8 µs a frame. The rest is work main defers: new ground read sooner, and one more re-seat of standing things. Every pair below ran main and the fix one after the other on the same seed, in the probe tree `pr2`, with `tf-baseT*` and `tf-fixT*` (timers only). Other sessions' Godot runs (4 to 8 processes) were going throughout.

**1. The slow emulation as briefed (feet_check --slow, the work clock).** Mean wall time of a fill call:
- **big split, 10 seeds:** main 1,326.3 µs, the fix 1,369.3 (+3.2%). Per seed it runs from -2.4% to +14.1%, and a repeat of seed 5 read -14%, so the noise is about ±10% a seed.
- **default, 3 seeds:** 1,179.5 against 1,169.0 (-0.9%).
- **small split, 3 seeds:** 2,085.7 against 2,343.3 (+12.4%). Seed 5 reads +34% and repeats.

Where small seed 5's gap comes from (`tf-*T3`, node time by job kind):

| | main | the fix |
|---|---|---|
| rebake nodes | 18,032 at 39.1 µs | 3,331 at 46.6 µs |
| new-tile nodes | 49,872 at 47.7 µs | 61,812 at 65.3 µs |

- The fix spends the budget its parts save on new tiles. Those are the fine tiles at the fight, on cratered ground, the dearest reads, reached sooner.
- The work clock charges every node 40 µs, so a frame of dearer nodes takes longer. That's the gap. The fix's ordering, mark asks and store merges add 7 µs a frame on that seed.

**2. Play on this PC (the wall clock, its own budget):** the fix is no dearer on any of six pairs:

| pair | main | the fix | change |
|---|---|---|---|
| big seed 2 | 3,820 µs | 3,773 µs | -1.2% |
| big seed 5 | 3,857 µs | 3,732 µs | -3.2% |
| big seed 10 | 4,112 µs | 3,861 µs | -6.1% |
| small seed 5 | 4,606 µs | 4,525 µs | -1.8% |
| small seed 8 | 4,392 µs | 4,197 µs | -4.4% |
| default seed 2 | 4,584 µs | 4,568 µs | -0.4% |

**3. A slow machine on the wall clock** (probe only: play's least slice, 750 µs of real time, and no frame room):

| pair | main | the fix | change |
|---|---|---|---|
| big seed 5 | 1,020 µs | 1,014 µs | -0.6% |
| default seed 2 | 905 µs | 921 µs | +1.7% |
| small seed 8 | 1,048 µs | 1,072 µs | +2.3% |
| big seed 10 | 976 µs | 1,011 µs | +3.5% |
| big seed 2 | 1,022 µs | 1,128 µs | +10.4% |
| small seed 5 | 1,069 µs | 1,220 µs | +14.1% |

There are two causes, both in main's design:
- **The reseat walk** (48 standing shapes a frame, outside the fill's budget). It begins once after the rebake queue drains. The fix drains sooner, so on two seeds of six it fit one more walk into the match (3 against 2). On big seed 2 the walk took 213 µs a frame against main's 139.
- **The budget is checked every fourth node.** At 65 µs a node, the fill can run up to three nodes past its slice.

**The fix's own work, per frame:**
- the order (leaves, the pick, holds, a begin's copy): 0.5 to 6.6 µs on the slow cases, up to 31 µs with this PC's 4.5 ms urgent budget and a long queue;
- the store merges: +0.2 to +2.3 µs;
- the mark asks: -0.1 to +1.0 µs.

**Two follow-ons, both in main's code and outside this patch:**
- count the reseat walk against the fill's budget;
- check the budget at every node.

Either would close the row. Both change main's pace too, so they need their own look and their own brief.

## Gates

On the fix tree (b2f45a591 with the patch), one job at a time, each under a time limit, every one passed:
- **The EP's render gate set** (docs/ep/gate/render-gates.sh's list): seam_sweep, ground_check, flight_check, flash_check, pane_check, lane_check, drawn_check --tiles, ground_link_check; feet_check (default, small split, big split); determinism (plain and --intro); cue_check, patch_check, shape_check, sky_check, flash_reg_check, depth_check, open_check, after_check, hud_words_check, stage_check, dev_keys_check.
- **horde_draw_check:** 69,558 checks, 0 failed.
- **validate.js:** 0 errors.
- **feet_check --slow:** default, small split and big split, all 0 over 8 units, the worst 1.0, 1.2 and 1.3.

**Golden-neutral.** The patch is render code only, and Simulation's golden runs the sim alone, which never reads it. Render's own determinism.gd gives the same finals on the fix as on main b2f45a591 (both run here): b9bfbd75c710e0c8 (seed 12345) and b113a1c138ec1805 (seed 4); --intro passes on both.

**Main has moved on.** Main is now f0824e807, after window 10. That moved none of these four files, and the patch applies there unchanged (git apply --check at the repo root). These runs were on b2f45a591, as briefed. Window 10's hovering start moves where the fights begin, so the landing gate should run on the new main.

## Look gate

I made web exports of main b2f45a591 and of main with the patch. Each had a scratch-only hook (`hook.diff`, not in the patch) that adds two page words:
- `bigplanet`: feet_check --size=big's match;
- `slowfill`: feet_check --slow's fill.

Tools' film scene `plain` (on main since 86d0af0cb) plays the match as the headless tools do, AI against AI with nothing staged. The clip is seed 8, ticks 331 to 430 (`--skip 330`, so clip frame N is tick 330 + N), 1280x720, split screen. Reduce flashing came first, then normal.

**Main draws the right pane's ground stale for 28 frames.** From tick 337 to tick 364 the ground in the right pane, around and beyond the fighter standing there, differs in every frame, in both modes:
- 37,000 to 40,000 pixels at ticks 338 and 364, and 26,000 to 28,000 at tick 350;
- the largest step is 145 to 159 levels;
- from tick 365 the two agree (under 120 pixels), and from tick 368 to 370 they're identical.

Main draws the hill beside the fighter in its old shape and shade; the fix draws it as it is now. The timing fits the show-time log: on main, seed 8's scorches from a beam at ticks 222 to 230 finish showing at about tick 355, with more still waiting, and the fix had them by about tick 292. That fit is an inference from timing; I didn't trace each tile.

The clip also differs in a small region of the right pane from tick 331 (about 4,000 pixels), the same kind of lag, and in a thin strip along a road edge at ticks 405 to 430 (under 900 pixels).

**The trench at tick 346 shows the same in view.** The dip under the left fighter is drawn in main's frames and the fix's alike. Only tick 347 differs in the left pane, by about 5,000 scattered pixels.

The stills have fighters in them, so they're git-ignored, in `docs/rendering/img/w10-fair-rebake/`:
- `slow-big-s8-{r,n}-t00008/20/34.png`: side by side (main left, labelled b2f45a5; the fix right, labelled with the patch's sha1), at ticks 338, 350 and 364;
- `-t00036`: tick 366, where main has caught up (the halves agree to 92 pixels), as the control;
- `right-pane-t338/t364-{r,n}-main-above-fix.png`: the right pane at full size, main above the fix;
- GIFs of clip frames 1 to 50.

Every pair that claims a difference differs (counts above), in both modes. Nothing in the clip dissolves, fades or blurs. The fix changes when ground is drawn, not how.

Flash: Tools' analyser (`tools/flash/analyse-frames.js`) reads all four clips the same, 0.5, main and the fix, Reduce flashing and normal. The clip is too short for its two-second cross-check.

## feet_check --slow: CI or nightly

Keep `feet_check --slow` as a check. It belongs in the EP's render gate set (docs/ep/gate/render-gates.sh) and a nightly, not in push CI.

Cost on this PC, one Godot job (2 processes), below-normal, alongside other sessions' runs:
- default `--slow`: 155 to 190 s;
- `--size=small --split --slow`: 160 to 185 s;
- `--size=big --split --slow`: 290 to 370 s.

All three come to about 11 to 12 minutes. CI's render job measured 14 of its 30-minute budget, so this would take it to about 26. The gate set and a nightly run have the room.

Each run needs a time limit (about 900 s for big). A script that failed to compile used to leave Godot idling in the main scene for ever: on 2026-12-08 a scratch variant of mine sat 7.7 hours like that. Tools' launcher guard on main (f0824e807) now stops such a run (exit 3) and sets a default limit of 7,200 s; `--time-limit 900` suits the big run.

## Records

`docs/rendering/runs/b2f45a59/w10-fair-rebake/`: the readings, the scripts and the probe variants' builders. Every run was on scratch copies of b2f45a591, one Godot job at a time (2 processes), at below-normal priority, with a fresh data folder each run and a time limit on each.
