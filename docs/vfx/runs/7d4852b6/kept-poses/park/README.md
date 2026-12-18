# Park: kept-poses (VFX, 2026-12-18)

The second park on the speed pick, on Animation's reads (`docs/animation/rush-brace.md`, "What VFX reads"): the copies along a lunge stand in Animation's kept poses, and the Land burst sits on the brace's tick. Cut on `fb86105df`; `apply.patch` (3 files, all VFX's: `render/vfx/dash.gd`, `dash_view.gd`, `tools/effects_check.gd`) is `git apply --check` clean on it. No data, schema or grant change.

## What it does

- **Copies on the kept poses.** For the second and third copy (the take-off copy keeps the wind-up pose, which is the more telling one), `VfxDash.ticks_back(leg, mark)` says how many ticks ago the body stood at that mark (the path has a point a tick), and the copy is `AnimCapsules.read_kept(view, RenderAnim.fighter(S, f).press_pose(back), ...)`, placed by the same mapping the copies used. It is skipped (the drawn body, as before) when `RenderAnim.rush_ring` is off, when no pose is kept, when the pose is older than the five kept, or when the entry faced the other way (`vface`), as Animation asks.
- **The Land burst on the brace.** The leg's own clock stands whenever it shows the burst: the leg's end and Animation's `brace.tick` are the same arrival (the rush's end), and the leg's clock is held through a hit-stop, which the sim's tick count runs through. Only when the leg has not shown the burst and has not ended (it is late) and `RenderAnim.fighter(S, f).brace.tick` says the arrival came within `burst_ticks` ticks does the burst show on the brace's tick. A brace from an earlier rush shows nothing. With `RenderAnim.rush_brace` off there is no brace to read and the leg's clock is the whole story, as today.
- Both fall back to today's with Animation's switches off; nothing else of VFX changes. `braced_ticks(slot)` stays as mine and the pose does not rely on it.

## Look gate (ADR 0010), Orb's state, step 3 (`&dash=pick`), Pile-On noon, same seed, before (main at `fb86105df`) against after (this patch)

Of 1500 ticks, **20 frames differ at noon and 11 at night.** At night they are a few pixels each (a copy's pose a tick off). At noon the two big ones are ticks 1329 and 1348: **the Land burst appears where the leg's own clock had missed it**, on a lunge whose leg was late; the ring and rays sit on the arrival, behind the fighters. Stills in the git-ignored `docs/vfx/img/speed-pick/` (`kept-poses-1329.png`, `kept-poses-1348.png`). The copies are not told apart by eye from the drawn-body copies: the kept pose and the drawn pose are the same solve; the gain is the exact tick for each copy and a brace that is on the tick. No dissolve, fade, blur or marker over a fighter.

## Flash (960x540 full size and half size all PASS; one clip at a time, below normal priority; general / area, limit 2.5)

| Clip | Mode | Before (main) | After |
|---|---|---|---|
| Pile-On noon | normal | 1.5 / 1.5 | 1.5 / 1.5 |
| Pile-On noon | Reduce flashing | not run | 1.5 / 1.5 |
| Pile-On night | normal | 1.5 / 2 | 1.5 / 2 |
| Pile-On night | Reduce flashing | not run | 2 / 2 |
| Two players (pileon2) night | normal | not run | 2 / 2 |
| Two players (pileon2) night | Reduce flashing | not run | 2 / 2 |

## Checks

`effects_check` passes in main's data and in Orb's state: 1446 ok, 0 failed, 0 script errors. New rows: `ticks_back` on a staged path (250 of 500 is two ticks ago, the end none, the first mark four); the copies in kept poses (50 in main's data, 69 in Orb's state, with Animation's read stood in by a stub); the burst on a brace that says the arrival is now while the leg still flies, and nothing for a brace from long ago (6 probes). `determinism --intro --seeds=12345,4,2 --ticks=900` (Orb's state) passed. (Its scene is computer against computer, which makes no lunges, so it mostly shows the new calls leave the sim alone when there is no leg.)

Not run: `hash_check` and the render gate set, which the EP runs; the rows that call Animation's real read (`RenderAnim.fighter`, `read_kept`) need a pane, so they are seen in the web clips above, not in `effects_check`.

## Left open

- The brace's tick and the leg's end were not measured against each other in a real run: they are the same arrival by construction, and Animation's `_test_rush_brace` holds `tick` to within a tick of the blow's landing. The two frames above are the cases where they differ.
- The take-off copy still uses the wind-up pose from my own snapshot. If Orb wants it from the kept ring it can only reach five ticks back, which is not the wind-up.
