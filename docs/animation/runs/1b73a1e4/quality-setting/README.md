# quality-setting: the animation level as a setting of its own

For Performance's Light plan. Note: `docs/animation/quality-setting.md` (in the tree, not in the patch).

- `quality-setting.patch` (render/anim only): `RenderAnim.quality_pref` and `quality_for`, three rows in `_test_quality`, and `render/anim/tools/level_bench.gd` (the cost bench).
- `grant-main.patch`: three lines in `render/core/main.gd` (Rendering's file): the level comes from `quality_for(low)`. It needs the first patch. With `quality_pref` at `""` it is exactly today's behaviour.

Applies on dc6644ca1. UI's Performance row sets `RenderAnim.quality_pref = "low"` for Light and `""` otherwise. Not `minimal`: see the note.
