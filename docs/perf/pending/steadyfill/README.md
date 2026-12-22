# --steadyfill: a grant request to Rendering (Performance and Platform, 2026-12-21)

**Asks:** the two added lines in `steadyfill.patch`, in `render/core/main.gd` (Rendering's). Not applied.

**Why:** the ground's tile fill gives itself more time when frames are slow (`tile_ground.gd` `_fill_slice`), so an uncapped bench can show a saving as between 1.0 and 1.5 times smaller than the work saved. `--steadyfill` sets the existing `RenderTileField.steady_fill`, so both sides of a before-and-after fill the same ([detail](../../speed-rows-1-2.md)). `flash_capture.gd` already sets it for pictures.

**Cost:** none unless the word is passed. No look changes.

**For Rendering to decide:** whether the word also joins `LOCAL_ONLY_ARGS`. That list is about what a web page's URL may set, and this word is not on the public list either way, so I left it out of the patch.

**Checked:** `git apply --check` passes on c78142026. Not run.
