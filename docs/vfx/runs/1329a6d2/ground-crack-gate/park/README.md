# Park: ground-crack-gate (VFX, 2026-12-18)

The grant line Rendering's ground B plan asks for (`docs/rendering/ground-b-plan.md`, G1): while `GROUND_CRACKS` is on, VFX's crack strips are not built and not drawn. Off keeps today's. The rules question (what the shader keeps from `crack_gen`, what the toy replaces) is answered in `docs/vfx/crack-rules-handover.md`.

## What it is

`apply.patch`, 2 files, both VFX's own (`render/vfx/vfx_hub.gd`, `render/vfx/tools/effects_check.gd`); `git apply --check` clean on HEAD `fc56cc606`, and clean on top of the speed-pick patch (checked with it applied first).

- `VfxHub.ground_cracks` (default false). `cracks_enabled` becomes a property: it reads `asked and not ground_cracks`, and a write only sets `asked`. Every reader (the hub's crack building, react.gd, the layer's view and shard visibility) sees it off, and so does the F6 key, with no edit at their sites. Nothing else of VFX changes.
- **Rendering's one line** in their G1 park: `host.vfx.ground_cracks = RenderLook.GROUND_CRACKS` (where `host.vfx.cracks_enabled = true` is set today, `render/core/main.gd`, and again if the switch can change in a run). Until that line exists nothing changes.
- A row in `effects_check` (4 checks): on as the game asks; off for every reader with the switch on; a key cannot bring it back; back as asked when the switch is off.

## Checks

`effects_check` on a scratch tree of HEAD plus this patch, main's data: 1428 ok (1424 + the 4 new), 0 failed, 0 script errors. Not a look change (with the switch off nothing differs), so no look gate.
