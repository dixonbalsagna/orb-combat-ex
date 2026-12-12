# line-marks (Rendering, 2026-12-12): the ground line in front of the fight stops re-reading every crater

The foreground line (`RenderTileGround._profile`) holds the ground in front of the fighters below the sight line. Performance found that re-reading it causes the brawl's frame drops (`docs/perf/runs/e3e708949/pile-on-feel/README.md`). Two patches, for main at `900806272` or later (checked on `a959d9817`):

| Patch | Files | Owner |
| :--- | :--- | :--- |
| `line-marks.patch` | `render/core/` (`line_marks.gd` new, `tile_ground.gd`, `tile_field.gd`, `look.gd`) and `render/tools/fore_line_check.gd` | Rendering |
| `store-near.patch` | `sim/world/store.gd`, `sim/world/tools/store_near_check.gd`, one line in `tools/world-checks.json` | **World's and Tools': needs a grant** |

They apply alone or together, in either order.

## 1. Which term fires

Counted in Performance's own scenes at `900806272`, every trial row on. "Frames" are counted per view, so two players give two a frame.

| | Brawl, 1 player | Brawl, 2 players | Plain chase, 1 player | Plain chase, 2 players |
| :--- | ---: | ---: | ---: | ---: |
| Frames with a re-read | 23% | 70% | **81%** | **89%** |
| Re-reads with a camera term (step, zoom, heading) | 63% | **95%** | 98% | 99% |
| Re-reads from `storeN` or `field.version` alone | 37% | 5% | 2% | 1% |
| Marks scanned a read (mean) | 2,025 | 3,349 | 0 | 0 |
| Points that took the store's whole read (two scans and a terrain sample) | 39% | 56% | 0 | 0 |

- **The camera's own movement fires it**, not edits elsewhere on the planet. With two players, edits alone are behind 5% of re-reads.
- **The plain chase re-reads more often than the brawl.** Performance's 0% there came from a cost threshold. The chase has no marks on the ground, so a read is almost free.
- **So the cause is what one read costs on cratered ground.** Each of its 64 points scanned every mark in a 1,024 unit box of the store.

## 2. The fix

- **`line-marks`: the marks are kept by column.** They don't move when the camera does, so each 2 unit column along the line is asked of the store once and kept. A new mark clears only the columns it can reach. A rollback (LAN play) clears only those near the records that changed. A turning line is never kept and reads as before.
- **Far-off edits.** A mark or tile that isn't under the line brings no re-read while the camera stands still. If the camera has moved at all, the line is read on the same frames as before: my first version skipped those too, and the line sat up to 8 units to one side of main's.
- **`store-near`: each ask of the store is cheaper.** The picture's reads scan a short list of the marks near the point, and the whole read takes one pass instead of two. **The answers are the same to the bit.** The sim's own reads (`heightDelta`) don't use it.

Store asks a read, same scenes, `line-marks` alone:

| | Before | After |
| :--- | ---: | ---: |
| Brawl, 2 players | 64 | **3.8** |
| Brawl, 1 player | 64 | **9.8** |

**One read can still ask up to about 80 times**, when a fresh crater lands in view (32 new columns, then the points past them). That is up to a quarter more than today, on those frames only. `store-near` makes each of those asks cheaper, so I recommend landing both.

## 3. The picture

Same-tick web captures of main against both patches, 1,500 ticks, seed 1, rooftop smash and pack landing on, at 1280 by 720, with Reduce flashing on and off (both modes gave the same counts):

| | Identical frames | Worst frame |
| :--- | ---: | :--- |
| One player (roof hits at 129, 969, 1392; a house down at 969) | **1,500 of 1,500** | none |
| Two players (roof hits at 100, 743, 966, 1081, 1112; a house down at 1112) | **1,440 of 1,500** | 129 of 921,600 pixels differ by more than 16 of 255 (tick 744) |

- **Verdict: the same picture.** I can't see the difference on the worst frames at 2x. No lag and no pop: the line is read on main's frames, and a crater is in it on the next frame.
- **The two-player scene is the real test.** 962 of its line reads cross marks, at 24,949 points. The one-player scene's line crosses few marks (251 points).
- **Why any pixel differs:** between two columns the ground is taken as straight. Over a three-minute, two-player brawl (816,576 points) the line is within 0.12 units of the exact ground at 99 points in 100, and 3.2 at worst. A fighter is 75 units tall.
- I did not run the flash analyser: the largest difference is 0.014% of the picture.
- Stills, git-ignored because they show fighters: `docs/rendering/img/line-marks/` (seven pairs and `sheet-worst-frames-2p.png`).

## 4. The check rows

`render/tools/fore_line_check.gd` (about a minute, 15 rows) needs a line in `docs/ep/gate/render-gates.sh`. Each control below was run on a broken copy:

| Broken on purpose | Rows that fail |
| :--- | :--- |
| Any edit brings a re-read (main's rule) | both far-off rows |
| New marks clear nothing | exact, one far-off row, both near rows, again, one rollback row |
| A rollback isn't noticed | both rollback rows |

`sim/world/tools/store_near_check.gd`: the same bits at 14,000 points over every kind of mark, with the store growing and after a rollback. `--negative-control` fails 6 rows.

## 5. Gates

- **`line-marks` alone:** all 28 runs of the render gates exit 0 (`feet_check` at three sizes, fast and slow fill), with `fore_line_check` and Camera's `pile_calm_check`. `validate` passes and the golden is the same as main's.
- **Both patches:** `store_near_check`, `crater_flatten_check`, `globe_check`, the three field mark checks, `fore_line_check`, `feet_check`, `determinism`, `drawn_check` and `ground_link_check` pass. The golden is the same as main's.

The captures and the controls ran on this code. World's file in the capture build lacked only `nearShort`, the negative control's switch (off in play).

## Not measured

- **Time.** Other batches were running. Performance re-times with its own scenes.
- **The ground fill in a roof window (+1.3 ms).** `store-near` also shortens the tiles' own reads of the marks, with the same bits, so it should help without any tile coming later. I have not measured it, and `TILE_FILL_MAX_US` is unchanged.

## Apply

    git -c core.autocrlf=false apply docs/rendering/pending/line-marks/line-marks.patch
    git -c core.autocrlf=false apply docs/rendering/pending/line-marks/store-near.patch
