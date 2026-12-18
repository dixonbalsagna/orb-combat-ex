# crack-rows (World, 2026-12-18)

The EP's go (after d9cf3a42c): the one-line edit to `data/biomes/craters.json` from [docs/world/ground-b-rows.md](../../ground-b-rows.md): soil `"cracks": "turned_earth"`, sand `"cracks": "smoothed_ripples"` (both were `"none"`). Two lines, nothing else.

    git -c core.autocrlf=false apply docs/world/pending/crack-rows/crack-rows.patch

**Effect.** `cracks` is a look the sim never reads, and `craters.json` is folded into a replay's data hash only while `enabled` is true (`WorldContact.dataHash`; false in main's data). So no golden, hash or replay moves on main's data. In a state with the module on, the data hash moves like any craters.json edit. The schema takes any non-empty string for `cracks`.

**Checked** on a scratch tree of HEAD with the patch applied (made on d9cf3a42c):
- `git apply --check` on the repo root: clean. Patch has 0 CRLF.
- `node tools/validate.js`: 338 files checked, 0 errors, 2 warnings (the same two audio folders with no schema).
- `node tools/lint-determinism.mjs` ok; `node tools/ratchet-two-fighter.mjs` ok.
- Not run on the scratch tree (it has no `.git`; they read git or files this patch can't touch): validate's self-test (wants render/), the horde and scripts-table lints. The edit touches no script.
- craters_check tests the rows' numbers, never the crack names; no Godot run needed.
