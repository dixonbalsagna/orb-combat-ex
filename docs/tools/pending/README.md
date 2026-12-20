# Tools' parks

Owner: Tools and Pipeline. Nothing in this folder is run, validated or loaded by CI, `tools/validate.js`, the sim or Godot. A folder here is one park (a README and its patches); it is removed once it has landed or died. Check main before believing a park is unlanded.

Sorted 2026-12-19: the landed and dead folders and loose files were removed. Their account is in git history.

## Loose files still here

| File | Waits on |
| :--- | :--- |
| `apply-aura-fixtures.cjs` | VFX's `docs/vfx/pending/aura3d/` (it refuses until `data/vfx/aura3d.json` is in the tree) |
| `apply-movegen.cjs`, `xref-movegen.js` | Combat landing the generated moveset data (`docs/tools/movegen-ci.md`) |
| `combat-energy-schema.patch` | Combat landing the energy data (`docs/combat/pending/energy/`); the patch no longer applies and needs a re-cut |
| `subsoil-faces-schema.patch` | Art's `docs/art/pending/desert-tone-on-tone/`; needs a re-cut |
| `infer-schema.cjs` | Nothing: the tool that drafted several schemas, whose descriptions name it |
