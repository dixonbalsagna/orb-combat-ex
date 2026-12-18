# Swing-ease: no one-frame jump of the near ground when the sight line changes its points

Rendering, 18 December 2026, on the EP's go. It follows swing-line (landed). The sight line is the line of ground heights the foreground rule holds the near ground under (`RenderTileGround._profile`).

## The jumps

The near ground jumped for one frame wherever the sight line changed its points.

**A swing's first and last frames:**
- Out of a swing the line holds 128 points fixed to the planet (F2). In a swing it holds 64 points about the camera, read every frame (swing-line).
- crater_still measured 32.5 px on the rest swing's first frame on main's data. The swing's last frame measured 55 px in Orb's state earlier on 18 December.
- No row of crater_still looked at those frames.

**A zoom that halves or doubles F2's spacing:**
- This is the three single spikes of the earlier trace (ticks 107, 1013 and 1049). In Orb's state they measure 22.5, 32.3 and 36.9 px, and the spacing goes 32 to 64 to 32 units.
- On main's data the view never crosses the spacing's keep threshold, so they don't occur there. Rendering's earlier "gone" was read on main's data only and was wrong for Orb's state.
- crater_still's still row passed with them, as its 99-in-100 limit doesn't see three frames.

**The cause:** on the frame the points change, the held height is read from the other line at once. 64 points, or 128 at twice the spacing, can't hold a crater's front the way the finer line did.

## The change (behind swing-line's switch: on in Orb's state)

The shader mixes the old line into the new one over 10 frames (`RenderLook.LINE_EASE_FRAMES`).

1. **Keep the old line.** On the frame the points change (a swing's start or stop, or F2's spacing halved or doubled), `RenderTileGround` keeps the line the texture held as a second texture (`plane_old_tex`). It also keeps the great circle the old points lie on.
2. **Place it each frame.** During the ease, `_ease` sets three things from the camera's place on the old line:
   - the old line's first point from the camera (`plane_old_o`);
   - its spacing (`plane_old_d`);
   - its row offset, worked out as `plane_k` is (`plane_old_k`).
3. **Mix in the shader.** `tile_fore` (`tile_read.gdshaderinc`) reads the old line's height the same way it reads the new one and mixes the two by `plane_mix`:
   - 0 on the frame the points change, so the picture is the old line's;
   - then 0.1, 0.2 and so on, until the new line has it all after 10 frames.

It's a uniform branch: when `plane_mix` is 1, which is every frame outside an ease, the shader does no extra work.

**Two edge cases:**
- A cut off the old line, or the view turning round, takes the new line at once.
- A second change while easing keeps the first old line and the ease's count, so the picture moves by the ease's share alone. That's the frame the kept line is laid again.

**Why 10 frames and in the shader:**
- **A CPU ease came first.** It read the old line at the new points and wrote the mix into the texture. That left 17 px on the rest swing's first frame, because the swing's 64 points can't hold the 128 points' crater front.
- **More points in a swing was ruled out.** Reading 128 points through every swing frame would double the swing's store reads on cratered ground.
- **The shader mix is exact.** It costs nothing outside the ease's frames.
- **Over 6 frames,** each frame took a sixth of the change on top of a tip's own turn: up to 12.09 px in Orb's state.
- **Over 10 frames,** every eased frame is below the turn's own worst.

**The twins:**
- `RenderTileGround.fore_eval`/`fore_at` (the CPU's drawn ground) mix the old line in the same way.
- crater_still's own twin does too.
- drawn_check's twin reads frames with no ease, where `plane_mix` is 1.

**crater_still's new row 7, edges:**
- It covers every start and stop in the swing row (the rest swing and three tips: 8 edges), from the edge's frame to `LINE_EASE_FRAMES + 1` after it.
- With no new record, the worst point moves at most 12 px a frame.
- `--negative-swing` (swing-line off, and its ease) must now fail rows 6 and 7, exactly 2. That's CI's line, in the grant below.

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `swing-ease.patch` | Rendering | `render/core/tile_ground.gd`, `render/core/look.gd` (`LINE_EASE_FRAMES`), `render/shaders/tile_read.gdshaderinc`, `render/tools/crater_still_check.gd` |
| `grant-ci.patch` | Tools (CI) | `.github/workflows/ci.yml`: the swing negative control expects 2 failed rows, not 1 (and names the edges row) |

Both apply on 9f4a62612, checked on a clean copy of HEAD's files. No data file and no trial row: swing-line's own switch (`data/render/sight-line.json` `swingLine`, the `swing_line` row) turns it on.

## Checks

On scratch copies of ae30f951d with the patch. None of the patch's files changed up to 9f4a62612. One or two Godot jobs at a time, below normal priority.

**crater_still:**

| | Main's data | Orb's state (40 keys of 37 rows, 0 wrong) |
| :--- | :--- | :--- |
| All rows | 0 failed | 0 failed |
| still: median / 99 in 100 / worst frame | 0.84 / 2.90 / 9.9 px | 0.72 / 5.47 / **8.4** px (was 36.9) |
| swing: mean / 95 in 100 | 2.70 / 7.59 px | 4.18 / 8.04 px |
| edges: worst frame (at most 12) | **4.45** px (32.48 without the ease) | **9.34** px (a tip's own turn, the frame before its ease) |
| `--negative-swing` | rows 6 and 7 fail: exactly 2 (edges 32.48 px) | |
| `--negative-control` | exactly 3, as before | |

**The tile-ground set:** tile, fore_line, ground, drawn_place and drawn `--tiles` all pass on main's data and in Orb's state, with 0 SCRIPT ERROR.

**The web build** (Orb's state, with a scratch-only fixture that asks a tip every 150 ticks):
- The shader compiles. The ground draws and the console shows no shader error.
- The ease runs at each tip's start and stop: `plane_mix` 0, 0.1 and so on, up to 1.

**Flash:**
- **The stretch:** Orb's state, pileon1 seed 12345, ticks 1 to 400, at 1024x768, with the tips fixture (tips at 75, 225 and 375, each start and stop eased).
- **Kept lean:** one capture a mode, with no off pairing. The ease only moves the held ground's height for 10 frames.
- **The captures:** 6.4 and 6.6 frames a second, both valid. Read at scale 1 and 2.

| Mode | Read (scale 1; scale 2) |
| :--- | :--- |
| reduced | PASS (1/1.5/0.5; 1.5/1.5/1) |
| normal | PASS (1/1.5/0.5; 1/1.5/1) |

Each read gives general / area / 2 s memory.

**CI's data job** (41 node steps) passes. The git-listing steps ran with a throwaway scratch repo.

**Frame cost:** not timed. The extra work is two texel reads a vertex on 10 frames at each change, and one texture upload when the points change; none on any other frame.
