# inset-first-sweep: Camera's strip sweeps the buildings by its view cap from its first frame

**RETIRED 2026-12-20: already on main** (`115bcc1f7`).

Rendering, 2026-12-02. The EP's go on fix (a) from the clash-tick diagnosis (`runs/f5649140/clash-tick-view.txt`).

`inset-first-sweep.patch` (59 lines, sha1 f1777004) touches one file, `render/core/pane_world.gd`. It applies on main 63c83c91. It is render only: the sim is untouched, so the golden doesn't move.

## The fault

Camera's strip (the inset pane) first shows at a clash's outcome. Before anything draws, a pane sweeps the buildings its view can show (`PaneWorld.render`, then `PlanetView.see_more` for a second pane).
- A second pane's sweep reads its view cap from its own tile ground. But on the strip's first frame that tile ground doesn't exist yet: it is made later in the same render.
- So the sweep fell back to the camera frustum, which reaches 107,564 units along the line. That is 2,416 buildings, most of them never set before, about 40 ms on the web.
- From the second frame on, the cap gave 141.

## The change

1. The sweep moves into its own function, `_sweep`, unchanged.
2. On a second pane's first frame (no tile ground yet, the tile ground on), the sweep runs right after the tile ground is made and applied, so it has its cap.
   - Nothing is drawn in between.
   - A second pane's `planet.update` only sets its water and its spread clock. It reads no building.
3. The first pane, and every later frame of a second pane, sweep where they did.

## Proof

**The first sweep's count:** the clash scene, reduced, main 63c83c91 with and without the patch. Counted with Performance's view timers and Rendering's see_more probe (scratch hooks); record `runs/63c83c91/inset-first-sweep.txt`.

| The strip's first frame | main | + this patch |
| :--- | :--- | :--- |
| Buildings visited | 2,416 (no cap: the frustum's 107,564 units) | 141 (the cap's 6 pieces) |
| The visits | 56.3 ms | 0.6 ms |
| The strip's render | 64.2 ms | 9.0 ms |
| The frame's view time | 86.5 ms | 32.7 ms |

Both runs were invalid by load (50 to 75%, other sessions' Godot runs), so the times are upper bounds; the counts don't depend on load. The frame itself is about 2 s in both, because main doesn't yet have `warm-clash-meteor`.

**The clash, timed in the EP's quiet slot** (`runs/63c83c91/clash-reading.txt`): main 63c83c91 + `warm-clash-meteor`, with and without this park. Two rounds each, all valid by the load rule.

| | Median | The clash frame (its view) | The frame before | The pair | Two medians + 4 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Without this park | 19.2-20.3 | 72.5-79.1 (57.5-63.3) | 29.1-32.3 | 101.6-111.4 | 42.4-44.6 |
| With this park | 19.4-20.2 | 22.5-23.0 (19.3-19.8) | 29.0-30.4 | 51.5-53.4 | 42.8-44.4 |

(ms)

With this park the clash frame is cheaper than the frames after it (their median is 27.8 to 30.9). It is inside one median plus 4 ms on its own.

Paired with the frame before it, it is about 9 ms over two medians plus 4. That frame is 29 to 32 ms in every build, with or without either patch: the scene's struggle, not a first use.

**Under A-RENDER-08's acceptance** (the EP, 2026-12-02: alone within one median plus 4 ms, or with the frame before within two plus 4; either is a pass), the clash passes alone, with this park and `warm-clash-meteor` together.

**The picture is the same.** capture-web, the clash scene, reduced, ticks 101 to 150 drawn on both builds.
- All 50 frames are pixel for pixel the same: 0 pixels differ by more than 24.
- The strip opens at frame 41 (tick 141): frame 40 has no strip.
- `img/strip-first-frame.png` is the strip's corner of frame 41 from both builds. It has no fighters; the whole frames show them and stay in scratch.

**Gates** on main 63c83c91 + the patch: see Checked.

## Checked

- Import and web exports: 0 script errors.
- On main 63c83c91 + the patch: the EP's render-gate set exits 0 in all 25 runs: the 24 render checks, the three feet checks among them, and validate. VFX's effects_check exits 0 too.
  - One Godot run at a time, with a fresh data folder.
  - The first 10 ran before the EP's quiet window, the rest after it.
  - 0 shader or script errors in the logs.

## Not in this park

- Setting never-set buildings early in spare frame time (fix b), or Camera opening the strip a frame early (fix c). The EP: only if this falls short.
- The rest of the clash frame: pane 0's tile apply rises at the clash's camera move, and a 52 ms frame comes 2 ticks later. Not read yet.
