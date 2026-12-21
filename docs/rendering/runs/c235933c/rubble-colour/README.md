# rubble-colour (Rendering, 2026-12-19): the rubble's brown from World's heap records, and no street paint on lakes

Lands with World's `heap-records` (docs/world/pending/heap-records) and Netcode's `heap-records-grant`, after them:

    git -c core.autocrlf=false apply docs/world/pending/heap-records/heap-records.patch
    git -c core.autocrlf=false apply docs/net/pending/heap-records-grant/grant-netcode.patch
    git -c core.autocrlf=false apply docs/rendering/pending/rubble-colour/rubble-colour.patch

It calls `WorldStore.rubbleAt` and `WorldCraters.globeHeapRecords`, which World's patch adds. There's no switch of its own: it rides World's `craters.json` `globe.heapRecords` (trial row `heap_records`), so with that off nothing changes. The lake rule rides `TILE_STREET_DRY`, which is already on.

## The change

1. **The rubble colour** (`render/core/tile_field.gd`, `render/shaders/tile_vertex.gdshaderinc`). With heap records on, a fallen house's rubble is a `KIND_HEAP` record at its planet point, and `S.rubble`'s strip (what `rubble_at` reads by column) is empty, so the rubble had no colour at all.
   - **Where the height is stored.** A tile node baked with the store's marks (a field world, level 1 and finer) also reads World's own rule, `WorldStore.rubbleAt`: the tallest heap, less what a later crater dug. It stores the height in the ids texture's spare fourth channel, down from 255 in 2-unit steps (`RUB_STEP`; 255 means none, up to 510 units). Nothing else read that channel; it held 255.
   - **How it's drawn.** The vertex stage takes the larger of the strip's rubble and the records' (`v_rubble`), and the fragment tints it as before (`rubble_tint_h`, the rubble cell noise). A heap's round shape fades out with its height at the edge.
   - **No depth drawing.** The heap is in the ground's own shape, which the tiles already carry (World's README, item 2).
   - **When a heap appears.** A new heap re-bakes its tiles through the existing `_mark_ask` (`KIND_HEAP`, at the heap's radius).
2. **The cost.** One `rubbleAt` per node of a marks bake, over a tile's 729 nodes (`render/tools/rub_cost.gd` in scratch, Orb's state, seed 12345, 114 houses felled):
   - about 4 ms over a felled town;
   - 1.3 ms elsewhere;
   - 0.5 ms with no heaps at all.

   So a node reads only while the store holds a heap (`_heaps_now`, re-checked when the store's count or hash changes, the same key as `WorldStore._index`). Bakes are budgeted per frame (`spend`), so the cost lengthens a re-bake rather than a frame.
3. **No street paint on lakes** (`render/shaders/terrain.gdshaderinc`; World's playtest-1219, Orb's "roads in lakes"). A district's paint covers its whole stretch, so where a lake or river cuts a district the road ran into the water. With `street_dry` (on), the paint now skips standing water (`v_wet > 0`) as it already skipped the sea.

## Checked

Scratch trees: HEAD (bdefca363; nothing in these three files has changed on main since) with World's and Netcode's patches applied, main's data and Orb's state (`tools/orb-state.mjs`: `heap_records` on).

- **World's `heap_records_check`:** 0 failed in both states.
- **Every render gate (23) in both states:**
  - main's data: all pass;
  - Orb's state: all pass except `crater_still`'s edges row, 14.44 px a frame against 12. That's the same figure as main's own: the swing-edge item 4, which this doesn't touch.
- **After the last step** (the lake rule, the heap check): `drawn_check --tiles` and the ground gates again (tile, ground, ground_link, ground_marks, drawn_place, fore_line, crater_still, shadow_share), both states. The same, 0 script errors.
- **Flash, both modes:** PASS at 1024×768, scale 1 and 2 (0.5 / 0 / 0.5, 0 of 1). That's Pile-On at a town (x 68,800, seed 12345) with every house within 1,400 units felled at tick 120 (114 heaps), 300 frames.
- **CI's data job:** 41 of 41.
- **Look:**
  - The same felled block without and with the colour (scratch; they show fighters).
  - Without: no rubble shows at all.
  - With: the rubble's brown stones over each heap, fading at its edge with the heap's height.
- **Lake rule:** the lake and river paint has no still of its own (no lake under a district at the capture poses). The test is one condition beside the sea's.

## Files

- render/core/tile_field.gd
- render/shaders/tile_vertex.gdshaderinc
- render/shaders/terrain.gdshaderinc
