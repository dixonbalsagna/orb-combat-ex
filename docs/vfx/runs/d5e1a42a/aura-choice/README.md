# aura-choice (VFX, 2026-12-20; NP-02): a player's own aura

**Apply after `docs/vfx/pending/find-maker/`** (it uses the find maker's cost rule and `data/look/energy-limits.json`). It applies with or without `collapse-debris`. The contract for UI, Netcode and Rendering is `docs/vfx/aura-choice.md`.

`apply.patch` (all VFX-owned; no grant needed):

- `render/vfx/look/aura_choice.gd` (new): the patterns and colours, `clean()`, the look a choice stands for, the limits.
- `render/vfx/look/aura_preview.gd` and `shaders/aura_preview.gdshader` (new): the menu's preview.
- `render/vfx/look/look_profile.gd`: `wear(slot, pattern, colour)`, `take_off()`, `take_off_all()`; the second player told apart.
- `render/vfx/look/energy_view.gd`: each rectangle draws its own slot's look; reduced motion.
- `render/vfx/look/shaders/energy_core.gdshaderinc`, `energy.gdshader`: the limits moved into one function both shaders call; `uCalm` (reduced motion) and `uNoRed` (chosen auras).
- `data/look/look.json`: `choice` true, `patterns`, `partner`; its schema.
- `render/vfx/tools/effects_check.gd`: 16 rows.

Nothing on screen changes until something calls `wear()`. No caller exists yet. `choice` true adds the look's shader to the boot warm-up.

## Checks (scratch tree: main at f7982a64e plus collapse-debris, find-maker and this)

- `effects_check`: 1485 ok, 0 failed, on main's data and again in Orb's state.
- UI's `docs/ui/pending/aura-step/` sends the same choice and reads it the same way as `clean()`; `VfxAuraPreview` can replace its sketch.
- `tools/validate.js`: 0 errors; `--self-test` 10739 of 10739.
- A web build draws both shaders: two preview cards, and two players with the same choice told apart (one still; the aura forced on for it).
- Not run: the flash reading (owed, above), the determinism and render gates.
