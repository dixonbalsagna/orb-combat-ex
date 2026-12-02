# whole-building-near: the near-line rule judges a building once

Rendering, 2026-12-01, on the EP's go. Fixes the grey cube and slab floating over planet 3's spot in World's far-streets look gate (`docs/rendering/runs/a40fcf09/far-streets-floating-parts.txt`). Lands with or before window 4.

`whole-building-near.patch` (48 lines, sha1 dd8e269a, cut on main 7758769a) touches two files:
- `render/core/planet_view.gd`;
- `render/shaders/building.gdshader`.

It changes only the picture; the sim and its golden are untouched.

## The fault

The tile ground keeps buildings out from between the lens and the fight (`bend.gdshaderinc` `globe_tower`, mode 3, the default):
- a building whose front face is past -30 of depth is removed;
- between -150 and -30 it comes down;
- behind -150 it stands.

The rule ran per drawn part, on that part's own anchor and half depth. A tower's crown pieces are narrower and shallower than its body, so their front faces sit further back. The body could be removed while a crown was only partly lowered, or not at all. On main this already happens:
- 5, 4 and 9 buildings on planets 3, 7 and 12 (medium) have parts lowered by different shares;
- planet 12 has a far tower whose crown stands with no body under it.

Far-streets puts such a tower (B1175) in front of planet 3's spot.

## The change

- **`planet_view.gd`:** the two building multimeshes carry custom data. Once, when the buildings' parts are made, each part gets:
  - its building's centre less its own (`-X`, `-Z`);
  - its building's half depth (`_depth(b).y / 2`, the footprint);
  - w = 1.
- **`building.gdshader`:** with w = 1, `globe_tower` gets the building's anchor and half depth instead of the part's. So the building is removed, lowered or kept as one, and a crown goes with its body. A part without the data (w = 0) is judged as before.

## Checked headless

- **Main 7758769a plus the patch, no other change:**
  - import has 0 script errors;
  - `golden.json` is byte-identical with and without the patch (both re-made);
  - the render gates pass 25 of 25 with 0 shader errors.
- **Web exports:** clean (0 errors) with and without the patch, and with World's far-streets.
- **Not provable headless:** a headless Godot keeps no MultiMesh data (its buffer is empty and every read returns the default). Whether the data reaches the shader is shown by the slot's stills, not here.

## In the slots (2026-12-01; record `runs/7758769a/whole-building-near.txt`)

- **Collapse, run-pixels worst of 4, without | with:**
  - normal: PASS 2 / 2 / 1 | PASS 2 / 2 / 1;
  - reduced: PASS 1.5 / 1.5 / 1 | PASS 1.5 / 1.5 / 1.

  Frames differ by at most 0.8%. A lowered building's low base now sits along its wall.
- **Planet 3's spot,** scratch capture-hook scenes, one tick of one match, with far-streets. The slab at 1,000 up and the cube at 3,700 up are gone, and nothing else in the frame changes.
- **A 40° swing past planet 7's village (main).** A house lowered mid-swing keeps its roof; before, it came down as a bare box. At rest, the front row's unevenly lowered houses line up. Nothing floats either way.
- **Fighter-free crops** in `img/`: `cube-`, `slab-` and `roof-...-before-after.png`. The whole frames show fighters, so they are in `docs/rendering/img/sizes/whole-building-near/` (git-ignored).
