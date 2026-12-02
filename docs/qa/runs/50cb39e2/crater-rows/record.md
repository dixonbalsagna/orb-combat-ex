# PR-038 and PR-051 re-read on main (QA, 2026-12-02)

**Tree:** main `50cb39e2`, Web export of a scratch copy; stills through `tools/machine/capture.mjs`, 1280 by 720, normal flashing mode, one capture at a time. No flash reading was taken.

**Not Orb's play.** The report behind PR-038 is Orb's 8 November match (build 1931a0f8, seed 3687423). It does not replay on main, whose sim has moved, so these scenes are staged. Rendering's pair on that play, on its own build with and without Art's look, is in `docs/rendering/runs/1931a0f8/terrain-step0-a.txt`.

**Changes in the scratch copy only:**
- the fighters' layer hidden (`render/core/pane_world.gd`), so no still shows a fighter;
- for the burn scene, one long beam burn laid with the game's own `WorldCrater.scorch` at tick 30 of the `plumedesert` capture scene: 33 samples, 256 units apart, centred on the first fighter, power 3.0 (`render/tools/flash_capture.gd`). The scene's camera ends up among city towers.

**Left is the old look** (`?nocraterlook=1`), **right is main's default**.

| Still | Scene | Old look | Main |
| :--- | :--- | :--- | :--- |
| `burn-old-left-main-right.jpg` | the staged burn, ticks 301 and 421 | a wide near-black slab with a hard edge over the ground | the slab is gone: a narrower cut with a ragged edge, the ground showing round it, dark brown inside |
| `crater-old-left-main-right.jpg` | the `collapse` scene's blast crater, tick 661 | broken flat patches with jagged edges | walls in stepped tones; the floor is still one broad dark brown area |

**Also looked at, no still kept:** the `clash`, `signature` and `ai` capture scenes (to ticks 1,100, 1,500 and 1,500; stills every 55 to 150 ticks). No black slab was seen in them with either look, so they say nothing either way about the black fill.
