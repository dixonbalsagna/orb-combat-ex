# Shader notes: traps for the next author

Rendering. These are things that cost a session time and aren't obvious from the code. Add to them.

## Don't name anything after a built-in constant (E, PI, TAU)

Godot's shading language has built-in constants: `PI`, `TAU`, `E`, and the rest the engine lists. A parameter or local variable with one of those names is a redefinition.

Ground B's G1 hit this (2026-12-18). It had a function parameter `float E` for a blow's energy.

**What it costs.** The web build's tile ground shader fails to compile, with "Redefinition of 'E'". A material whose shader fails is simply not drawn, so the ground vanished, and houses stood against the sky. A headless run compiles no shader, so every headless check still passed.

**How it was found.** The page's console was hooked before the game started: `tools/machine/capture.mjs frames ... --init-js` wraps `console.log`, `console.warn` and `console.error` into a global. `--info-js` reads that global back beside each frame, filtered for `SHADER|rror`. The ready-made command is in the G1 park's history: `docs/rendering/pending/ground-cracks`, or its run record once it lands.

**What guards it now.** `render/tools/ground_cracks_check.gd` row 5 lints the ground's shader includes (`ground_cracks`, `ground_depth`, `ground_marks`) for a declaration named `PI`, `TAU`, `E`, `SQRT2`, `INF` or `NAN`. Extend its file list when you add an include.

## Check a new ground shader on the web build, not just headless

The checks under `render/tools` run headless, on the dummy renderer, so they hold what feeds a shader (its tables and uniforms), never whether it compiles or what it draws.

For any shader change, take a still of the web build (`tools/flash/capture-web.mjs`). If the ground is missing, read the console as above.

## Hashes are Rendering's own

Use `own_mix` (`render/shaders/own_hash.gdshaderinc`; RL-292). Published GPU hashes (PCG, xxHash and murmur constants) are out, after RL-289. The ground's hashes are `gm_hash` and `gm_u01` in `ground_marks.gdshaderinc`, built on it.

## Derivatives before branches

`fwidth()` and `dFdx()` must be taken where every pixel of a 2x2 quad runs the same code. The tile ground's fragment takes `gd_place` and `gd_fw` (the place chart and its footprint) once, before any per-pixel branch, and passes them down.
