# Cel shading: the engine facts, checked

Rendering, 2026-12-22. For [cel-shading-technique.md](../research/cel-shading-technique.md) (Research). Read in our code and in Godot 4.7.2's own source (`skeleton.glsl`, `scene.glsl`, `mesh_storage.cpp`, `rendering_server.cpp`). **Nothing was drawn or timed.**

**In short: both recipes can be built in the renderer we have. Nothing in the page has to be dropped, three things in it change, and one of them makes the clean shadow edge cheaper.**

## Research's four questions

1. **Does a tangent survive skinning? By the source, yes, in any direction**, not only square to the normal. Skinning turns it with the bone and stops there; nothing in the skinning or the scene shader squares it up. Our own note of 2026-09-30 ([outline-normals-plan.md](outline-normals-plan.md)) says the opposite, from a crack test. I can't explain that note from the source, so **the first picture must settle it**. The window launcher runs picture tools only, so a small test of my own was refused, and I left it there.
   - If it holds, the shading direction goes straight into the tangent: about 4 bytes a vertex, and the three-number workaround in section 3 isn't needed.
2. **Do CUSTOM1 and CUSTOM2 reach a skinned body? Yes.** The engine binds all four custom channels the same way, straight from the mesh. They aren't turned with the bone, which is right for slots, distances and bias. **One thing to add:** `OutlineBake` rebuilds the mesh and carries only CUSTOM0's format, so it needs the same line for the other two.
3. **Is the missing anti-aliasing a choice? No, it's owed.** [fight-lanes-render.md](fight-lanes-render.md) noted it and proposed 2x as a quality setting; nobody built or timed it. The project setting wouldn't do it: each half of the split is its own viewport, so it is set on each. The cost needs a bench in a quiet window.
4. **Can one band function serve both tiers? Yes**, if it's the fighters' own. See the first change below.

## What changes in the page

- **The bands can't go in the shared colour function.** `flat_shade` also shades buildings, the ground, the crowd and the far towns. The fighters need their own, in `fighter_body.gdshaderinc`, which the underwater copy of the body uses too. Art's band edges are already written: lit from 0.55, mid from 0.18, a soft step about 0.02 wide (style guide, section 5).
- **The free first step is weaker than it looks.** The outline's direction leans 33 to 41 degrees toward the end cap at both ends of every part. On 14 of the 27 parts (hands, fingers, feet, neck, collars, pack, sashes) that reaches over half the length, and on the limbs over a quarter. With hard bands, the shadow edge would bend at every joint.
- **So bake a second direction that leaves the caps out**, and keep it in the tangent (question 1). It's a few lines in the same bake. Two parts still meet with a jump at a joint, because each part is smoothed alone; the picture will show whether that matters.

## Read and right

Tones aren't stepped (one value a facet, `shade` 0.35). The shade is a darkened copy. The light is fixed on the screen. The outline is 1.5 px at any window size. Seven palette colours sit in the vertices, one mesh a palette, six kept. The body has 27 bones, 2,332 triangles and 6,996 vertices. UV1 is free. A fighter takes two passes.

I didn't check the page's costs in tokens, its sources, or how it says other games work.

## The first picture

Research's test as written (Grist, one pose, today beside Flat beside Inked), with two additions: the tangent settled first, and Flat drawn from the cap-free direction.
