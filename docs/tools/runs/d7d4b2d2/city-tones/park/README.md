# city-tones: the two things city_check held that the data checks did not (2026-12-12)

For Rendering's retirement of `render/tools/city_check.gd` (docs/rendering/pending/loose-checks/README.md). Patch `city-tones.patch` (sha1 `dcfa7b551ab2b9e5578ca583072376d72210c20c`), cut on `d7d4b2d20`. Node tools and one doc row; no game file, no data, no new CI line.

```
git apply docs/tools/pending/city-tones/city-tones.patch
```

## What it adds (tools/lib/xref-art.js)

1. **Balcony and lobby tones** are now inside `city-looks-neighbours`. They are a tint's wall mid tone moved by the facade offsets (balcony spandrel, balcony slab, lobby wall), compared with what city_check put beside them: dark glass, bright glass, wall, and the trim over the lobby. One finding a tint, naming the widest step.
2. **`city-looks-tint-count`:** all looks together hold at most 20 tints (`RenderShapes.CITY_SLOTS`). The validator's self-test reads `render/core/shapes.gd` and fails if the two numbers ever differ.

The tones are compared as Art wrote them, on the mid tone, like the rest of that rule. The shader draws them closer together (it scales to the shadow tone and clamps to the wall), so this is the stricter reading.

## Today's data passes

Widest steps of 0.085: lobby against bright glass 0.074, lobby against trim 0.066, balcony against bright glass 0.064, the others 0.03 or less. 20 tints of 20. Art's file is not touched.

## Checks

`node tools/validate.js`: 354 files, 0 errors. Self-test 10567 of 10567. Four new invalid cases; with the two rules switched off all four fail, and with the validator's 20 changed to 21 the number check fails. check-scripts-table, record-paths, content screen and ci-budgets pass. Node only, no Godot.

## When city_check goes

Its self-check of fewer than 20 tints and the contrast reading are both covered above. What no data rule can see is the shader's own arithmetic; city_check did not read the shader either.
