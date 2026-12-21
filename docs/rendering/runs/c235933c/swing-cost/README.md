# Park: swing-cost (Rendering, 2026-12-20)

Cause 1 of Orb's frame drops while the view turns (`docs/perf/rotation-drops-2026-12-19.md`). While the fight's line swings, two of Rendering's per-frame reads went cold every frame:

- the sight line (`RenderTileGround._profile`) asked the mark store for 64 points one at a time (about 1.4 ms of its 1.7 ms a turning frame, editor);
- keep_off (`RenderTileField._bodies_off`) read about 17 ground columns a frame from cold (about 2.0 ms).

This park makes both cheaper with the same bits. Nothing on screen changes. It needs World's store-batch (`fd2b62e5c`, landed).

## What changed

| File | Change |
|---|---|
| `render/core/tile_ground.gd` | **The sight line on a turn asks the store once.** While the line turns (`RenderLineMarks` keeps nothing), the points at or over the sea are gathered and asked of `WorldStore.marksLessCarriedBatch` in one call (one lookup a 1,024 unit box), then added as before. A still line keeps its kept-by-column read. **The tile walk's centres are kept by tile key** (`_centre_of`, cleared when the level-0 size changes), not worked out again for every tile every frame. |
| `render/core/tile_field.gd` | **keep_off reads fewer columns.** A body's own column and the neighbour he's nearest always take his lift (`_body_at`), so they are now only claimed (`_off_claim`), not read first; the third column is read as before. **The bowls under the bodies are asked once** (`WorldStore.bowlsAtBatch`) instead of one `bowlsAt` a body. |

`apply.patch` (2 files, 85 lines) is cut on HEAD `ee2653345` with World's heap-records and my unlanded parks through the stepped build, **then the turn-snap park** (`docs/rendering/pending/turn-snap/`), so it applies after turn-snap. The rubble-colour, crater-bands, see-through and turn-snap parks also touch these two files. On a turn-snap tree the single batch call covers the turning line's grid points, and the still line and the small-tip marks read are left alone (`and not _turn`). World's single reads got about 3 times faster with their landing too, with no change here.

## Same bits

A scratch probe, two trees in Orb's state: HEAD with my parks and turn-snap, and the same with this park. It runs a Pile-On (horde on) of 1,500 frames, with a 90 degree swing asked every 150 frames (936 turning frames) and 31 craters dug along the fight. Every frame it hashed the body offset table (`_off`, `_off_col`), the drawn tile instances and the sight line's rows. The three hashes are identical at every 300 frames and at the end (final: hash 1370982681, tiles 2907619039, line 542824063 in both), on every turning frame with craters in the store.

## Measured

Held: Performance's turning A/B (pileon-chase, the city, a 90 degree swing every 5 s, one and two players, the base against this park) waits for a quiet machine. The numbers follow in a note when it has run.

## Gates

Every gate in both states (Orb's state and main's data), on the turn-snap base with this park:
- every render gate (after, cue, depth, flash, flash_reg, flight, ground, hud_words, lane, open, pane, patch, shape, sky, stage, fore_line, tile, drawn_place, ground_link, shadow_share, crater_still, drawn --tiles, ground_marks), dev_keys and horde_draw: all pass;
- crater_still's negative controls fail as they should (2 and 3 checks);
- determinism (default and `--intro`) and the drawn check pass;
- CI's data job: 44 steps, 0 failed.
