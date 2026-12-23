# Cel shading: the engine facts, checked

Rendering, 2026-12-22. For [cel-shading-technique.md](../research/cel-shading-technique.md) (Research). Read in our code and in Godot 4.7.2's own source (`skeleton.glsl`, `scene.glsl`, `mesh_storage.cpp`, `rendering_server.cpp`). **Nothing was drawn or timed here.** Research drew it the same day, and question 1 is corrected from that.

**In short: both recipes can be built in the renderer we have. Two things in the page change (below). The cheaper clean shadow edge this check first promised is gone: a direction kept in the tangent is lost.**

## Research's four questions

1. **Does a tangent survive skinning? No.** Corrected on 2026-12-22 from Research's capture ([cel-shading-technique.md](../research/cel-shading-technique.md), section 3).
   - **What was drawn:** once bones move the mesh, a direction kept in the tangent comes out 57 to 156 degrees wrong. Without bones it is right to 0.6 degrees. One already square to the normal is lost too, 59 degrees off. The normal itself is right to about 1 degree.
   - **What this check said before:** yes, from reading the engine's source. That was wrong. Our note of 2026-09-30 ([outline-normals-plan.md](outline-normals-plan.md)) had the result right, though the reason it gives doesn't fit Research's numbers either.
   - **The cause isn't known.** Don't keep a direction in the tangent of a mesh that bones move.
2. **Do CUSTOM1 and CUSTOM2 reach a skinned body? Yes.** The engine binds all four custom channels the same way, straight from the mesh. They aren't turned with the bone, which is right for slots, distances and bias. **One thing to add:** `OutlineBake` rebuilds the mesh and carries only CUSTOM0's format, so it needs the same line for the other two.
3. **Is the missing anti-aliasing a choice? No, it's owed.** [fight-lanes-render.md](fight-lanes-render.md) noted it and proposed 2x as a quality setting; nobody built or timed it. The project setting wouldn't do it: each half of the split is its own viewport, so it is set on each. The cost needs a bench in a quiet window.
4. **Can one band function serve both tiers? Yes**, if it's the fighters' own. See the first change below.

## What changes in the page

- **The bands can't go in the shared colour function.** `flat_shade` also shades buildings, the ground, the crowd and the far towns. The fighters need their own, in `fighter_body.gdshaderinc`, which the underwater copy of the body uses too. Art's band edges are already written: lit from 0.55, mid from 0.18, a soft step about 0.02 wide (style guide, section 5).
- **The free first step is weaker than it looks.** The outline's direction leans 33 to 41 degrees toward the end cap at both ends of every part. On 14 of the 27 parts (hands, fingers, feet, neck, collars, pack, sashes) that reaches over half the length, and on the limbs over a quarter. With hard bands, the shadow edge would bend at every joint.
- **A second direction that leaves the caps out would cure that, but it has no cheap place to live.** The tangent is out (question 1). The one way seen to work is Research's: that direction in the normal, and the outline drawn from a second copy of the mesh, which costs more memory and works the bones out twice. Two parts still meet with a jump at a joint, because each part is smoothed alone; the picture will show whether that matters.

## Read and right

Tones aren't stepped (one value a facet, `shade` 0.35). The shade is a darkened copy. The light is fixed on the screen. The outline is 1.5 px at any window size. Seven palette colours sit in the vertices, one mesh a palette, six kept. The body has 27 bones, 2,332 triangles and 6,996 vertices. UV1 is free. A fighter takes two passes.

I didn't check the page's costs in tokens, its sources, or how it says other games work.

## The first picture

Research's test as written (Grist, one pose, today beside Flat beside Inked). It has settled the tangent; Flat is drawn from the outline's direction, caps and all.
