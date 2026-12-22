# Cel shading: how to make a 3D fighter read as drawn (the technique half)

For Orb. Research & Prototyping, 2026-12-21. Art's half says how it should look: [cel-shading-look.md](../art/cel-shading-look.md). This half says how to get there and what it costs. Updated 2026-12-22, after the first picture. **Nothing is in the game yet, every cost is a guess, and frame time isn't measured.**

**My pick is the middle recipe, "Inked". Build the cheap one, "Flat", first: it's the first half of Inked, and it improves every fighter we already have.**

## What the first picture showed (2026-12-22)

One fighter, one pose, drawn in the game's own renderer three ways, plus a slow quarter turn.

- **Inked reads best.** Much of that is the face: neither of the others has one, and Flat with a face hasn't been drawn.
- **Neither look flickers in a slow turn.** Flat has no patch of tone that flips. Inked has four small ones in 90 steps, 8 pixels at worst.
- **There's a cheaper way to build Flat.** It can take its shade from a direction the outline already uses, on the bodies we have now. That changes 6.5 percent of the fighter's pixels, in small patches near the ends of parts such as the hem, elbow and knee.
- **Four things to drop:** the separate shading direction, the light edge on skin (it leaves white patches on a hand), the all-dark neck (a short chin shadow instead), and the heaviest outline.
- **Not shown:** a punch, a flight, or the cost in frame time. The plan for those is [cel-shading-next-test.md](cel-shading-next-test.md).

## Where we are

The fighters aren't cel shaded yet. Every small face of the body gets its own brightness, so one arm shows many slightly different tones. That's what makes it look like a low-poly model. We do have two drawn things already: a dark outline, and light blows that move in held poses, 30 a second.

## What makes a 3D body look drawn

In order of how much each one does for us:

1. **Flat tones.** Two or three per colour, with a hard edge between them. The shade is its own colour, leaning violet, and never just a darker copy.
2. **A clean shadow edge.** The edge has to run smoothly down an arm, not zigzag along the model's faces. Studios do this by telling the body to take light as if it were a simpler shape.
3. **Lines.** The outline does most of the work. Inner lines come second: where a sleeve ends, or where one part crosses another.
4. **Shade you choose.** Some shadow is painted on for good, such as under the chin, because true light puts it in ugly places.
5. **Poses.** Strong poses, held, then a snap to the next. Showing fewer frames isn't enough by itself: one studio tried it and said it looked like 3D dropping frames.
6. **Drawn faces, highlights and stretched shapes on fast hits.** These matter most in close-ups.

**Size decides what you'll notice.** On a 1440p screen a fighter in a close fight is about 160 pixels tall, and the head about 27. Tones, outline and pose carry that view. Eyes, seams and rivets only show in close-ups, menus and face cut-ins.

## How drawn colour gets onto a model

- **Colours by number.** Each piece of the body stores "jacket" or "skin", not a colour. The fighter's palette fills it in, and one rule makes the shade and the light from each colour. A new colour scheme is a few numbers.
- **One shared sheet of marks.** Eyes, mouths, seams, folds, rivets and scratches live on one sheet that everybody uses. Each is stored as a shape, so it stays sharp up close.
- **Lines from the model's own edges.** We mark which edges get ink. The line is then the same thickness on every fighter, at any zoom.

That's what keeps fighter twelve matching fighter one. A player-made fighter picks from the same palette, sheet and lines, so it matches too.

## Three recipes

| | What you'd see | Rough cost |
| :-- | :-- | :-- |
| **1. Flat** | Clean two- or three-tone colour, violet shade, a thin light edge, and an outline that keeps its weight on a big screen. Works on today's bodies, for everyone at once | 0.5M to 1M tokens, once (under 1 percent of a week) |
| **2. Inked** | Flat, plus inner lines, drawn eyes and mouths that change with the mood, shadows placed where we want them, and seams, folds and scratches | 2M to 4M more, once, then 0.2M to 0.5M a fighter |
| **3. Hand-painted** | Inked, plus shade and light painted separately for each fighter, light directions edited by hand, and special stretched shapes for big hits. The closest to a drawing in close-ups | 1M to 2M more for each fighter, and a lot of your eye |

None of them should slow the game in a way you'd feel. All three are drawn in the same two passes a fighter takes today.

**Why not the richest?** The studio best known for this look built one character from about 40,000 polygons and 460 bones. Ours have about 2,300 triangles and 27 bones. We can borrow the tricks, but not that much handwork. Hand-painting also drifts from fighter to fighter, and a player-made fighter could never have it. If you love one fighter's close-up later, we can add it for that fighter.

## The smallest real test (done 2026-12-22, except the comparison with Art's drawing)

**Grist, one pose, three treatments side by side: today, Flat and Inked.** Shown at fight size and in close-up, next to Art's drawing of the same pose. Each one also turns slowly for a few seconds, because tones that look right in a still can flicker when the body moves.

I left Hand-painted out. On today's stand-in body there is nothing worth painting, so the picture would be unfair to it.

It passes if it looks like the drawing and not like a toy, and if nothing flickers in the turn. Cost: about 0.5M tokens (a guess).

## The one thing to decide

**May the fighters lose the faceted, low-poly look?** A smooth shadow edge hides the facets. You can't have both on one body.

I'd say yes for fighters, and keep the facets on the ground and buildings. The fighters would then be the cleanest thing on screen. You can answer from the test picture.

**Cheap to change later:** tones, shade colours, line thickness. **Not cheap:** which edges get ink and how the face is laid out, because those are built into every body. So the test should come before any body is modelled.

---

# Technical notes

For Rendering, Art, Animation and the EP. Marks: **M** read in our code or measured by us, **C** cited (list at the end), **G** guess.

## 1. What the game draws today

| Thing | State | Where |
| :-- | :-- | :-- |
| Tones | **Not stepped.** `base * (1 - shade + shade * lam)`, a continuous value per facet, `shade` 0.35. The style guide's three bands (§5 item 1) were never built | `flat_shade` in `render/shaders/color.gdshaderinc` (M) |
| Shade colour | A plain darkened copy, against the style guide's ramp rule (3.2) | the same (M) |
| Facets | Each face's normal from screen derivatives, so the facets are the look | `fighter_body.gdshaderinc`, `fragment()` (M) |
| Light | One fixed direction in view space, so it stays put on screen, as Art asks | `FLAT_LIGHT` (M) |
| Outline | Inverted hull as `next_pass`, smoothed push direction baked in, no cracks. 1.5 px, a placeholder until Art sets it | `fighter_hull.gdshaderinc`, `OutlineBake`, `RenderLook.OUTLINE_PX` (M) |
| Inner lines | Only where the hull of a near limb sticks out over what is behind it. None at material changes. None where two parts intersect (C: Toon Line slides) | (M) |
| Colour | Seven palette colours written into vertex colours, so there's one mesh per palette, in a cache of six. Vertex alpha is the tint mask | `AnimRig.mesh_for`, `MESH_CACHE` (M) |
| Textures, UVs | None on fighters. UV1 is free; UV2 holds outline reach and bone; CUSTOM0 holds the rest position | `OutlineBake` (M) |
| Light edge, drawn highlight, drawn face | None | (M) |
| Pose rate | `snappy` solves at 30 Hz (light, rush, chain); `fluid` at 60 Hz (heavy, power, launch). Orb's mix of 2026-10-01 | `data/anim/profiles.json` (M) |
| Smear | The body is drawn ahead or behind for a few ticks. No stretch in any shader | `anim_fighter.gd` (M) |
| Anti-aliasing | None set: no `msaa` in the project file or the render code | (M) |

## 2. Each technique: what it buys, what it costs, whether we have it

"Free" means arithmetic inside the body's existing pass. GPU render time is 0.07 ms mean on the development machine (`docs/perf/budgets.md`), and the frame is limited by the CPU. **The rule that follows: spend in the shader and the bake, not in passes or in per-frame script.** No integrated GPU has been read.

| Technique | Buys | Cost in our renderer | Have it? | Sure in Compatibility? |
| :-- | :-- | :-- | :-- | :-- |
| **Stepped tones** | The largest single change | Free | Specified, not built | Yes: plain arithmetic |
| **Shade as its own colour** | Shadows look painted. Illustrators' shadows go cool, not black (C: Illustrative Rendering) | Free | No | Yes |
| **Edited or simplified normals** | A smooth, stable shadow edge | Free at run time from the outline's direction. Any other direction needs a second mesh | No, but section 3 has a free first step | First step **yes, drawn** (M). A direction kept in the tangent **fails** (M) |
| **Painted shade bias** | Permanent shadow where Art wants it, and none where it's ugly | One number a vertex | No | Yes, on CUSTOM1 (we already read CUSTOM0 on the skinned body) |
| **Outline by hull** | Most of the "drawn" read. In one study about 75 percent of artists' lines fell within 1 mm of another artist's, mostly along the outer contours (C: Where Do People Draw Lines?) | Have it: 1 draw a fighter | **Yes** | Yes |
| **Outline by screen** | Lines where parts intersect | A full-screen pass in each pane. The normal buffer is Forward+ only, so depth edges are all we'd get (C: Godot docs) | No | Depth only. **Not recommended** |
| **Inner lines** | Seams, hems, muscles, overlaps | Free by section 4's method; up to three numbers a vertex | No | **Yes, drawn** (M), for lines at the ends of parts, with one number a vertex |
| **Light edge (rim)** | Lifts the figure off a dark background | Free | Specified, not built | Yes. Risk: on coarse meshes a rim comes out too broad (C: Illustrative Rendering) |
| **Drawn highlight** | Metal, hair, glasses | Free: a hard threshold, or a shape on the sheet | No | Yes |
| **Lower pose rate** | Weight and snap | Saves CPU | **Yes**, for light blows | Yes |
| **Squash and stretch, smears** | Speed without blur | Free: a vertex stretch along the velocity, **the same in body and hull** | Half: offset yes, stretch no | Yes. **Untested** |
| **Stencil outlines** | Nothing we need | Another pass | No | Added with Compatibility support (C: PR 80710), but the docs call stencil experimental. Avoid |

**On pose rate.** In the studio interview, the chief animator says the team thinned 60-frame curve animation first and got "3D with dropped frames". Animators then built it pose by pose: about 15 poses a second in cutscenes, and 1 to 4 frames a pose in fights. Our `snappy` profile also halves the solve rate, so the same risk applies. What saves it is the hold and the 2-tick snap, not the 30 Hz. I wouldn't go lower.

## 3. The shadow edge: a free first step, then the full version

**The problem in numbers.** The body's tubes have 8 sides on the trunk, 6 on the limbs and 4 on the hands and feet (`AnimRig._parts`). Neighbouring faces turn roughly 45, 60 and 90 degrees apart. Put three hard bands on those normals and a whole strip of a forearm changes tone in one frame as it turns. **Bands without smoother normals would look worse than today.** That's why the Flat recipe includes both.

**Free first step: use this one.** `OutlineBake` already writes a smoothed direction into `NORMAL` for the outline, and skinning turns it with the bone. Shading from it needs no second mesh. The end caps tilt it near each part's ends, so the shade bends a little there. Measured on Flat (M):
- in the still, 6.5 percent of the fighter's pixels differ from the version that leaves the caps out;
- through the turn, 6.6 percent of the body has another tone on average, and neither version has a patch that flips.

Two open points: Inked hasn't been drawn this way yet, and each part is smoothed alone, so the shadow edge may still jump at a joint in a real move.

**The tangent fails (M, 2026-12-22, Godot 4.7.2, Compatibility, in a window).** We tried to keep a second direction in `TANGENT`. Once bones move the mesh, it comes out 57 to 156 degrees wrong. Without bones it's right to 0.6 degrees, and `NORMAL` is right to about 1 degree with them.
- **The cause isn't known.** Rendering's September note ([outline-normals-plan.md](../rendering/outline-normals-plan.md)) had the result right: a direction kept there is lost. Its explanation, that skinning squares the tangent up to the normal, doesn't match our numbers either. The reading of the engine's source on 2026-12-22 ([cel-shading-check.md](../rendering/cel-shading-check.md), question 1), which said the tangent survives, was wrong.
- **So this page's own way round is out too.** It relied on a tangent already square to `NORMAL` surviving. That one came back 59 degrees off.

**Full version, only if the free step isn't enough.** Shade from a second normal that Art controls: a cylinder for a trouser leg, an egg for a head. Published work blends the mesh's normals toward a smoothed mesh, a cylinder, an ellipse or a sphere (C: X-Toon). The studio copied trouser normals from a cylinder and edited faces by hand. The one way we've seen work is to put that normal in `NORMAL` and draw the outline from a second copy of the mesh. It's still two draws a fighter, but it takes more memory and the bones are worked out twice.

**On the high tier** the same normal feeds Rendering's shared band function (`docs/rendering/forward-plus-plan.md`, section 4). A fighter should not cast real shadows on their own body, or the messy shapes come back. That plan's limit of one band's drop in shade fits.

## 4. Inner lines without a texture

- **Method.** Each triangle corner stores its distance to the triangle's inked edges, and a large number for edges with no ink. The fragment draws ink where the interpolated distance is under half the line's width in pixels, using `fwidth`. It's single-pass wireframe drawing (C), limited to chosen edges.
- **Why it suits us.** Our triangles share no vertices, which the method needs. Width is set in pixels, so lines match on every body and at every zoom. No texture, no extra pass.
- **Which edges.** Material changes come free from the palette slots. The rest is a list in the body file: hems, belt, collar, knuckles.
- **Limits.** Lines follow mesh edges only. The studio also shapes its mesh around its lines. Small notches are possible where a line turns a corner.
- **Far off**, inner lines go first, then the light edge, as Art asks. Fade the *width* to zero with size, not the opacity.
- **The studio's own method** is lines in a texture kept strictly horizontal and vertical, with the UVs bent to suit. It's sharp, but it is handwork on every body.

**Outline width.** It's 1.5 px whatever the window. That is about 1.9 percent of a melee fighter's height at 720p and 0.9 percent at 1440p, so the line looks half as heavy on the bigger screen. The style guide's formula caps at 3 px and has the same fault. **Suggest a share of the fighter's height, with a floor in pixels.** One number per vertex can thin the line on faces and hands, multiplied into `UV2.x`.

**Anti-aliasing.** Compatibility has MSAA 3D and SSAA, but no FXAA, SMAA or TAA (C: Godot docs). MSAA smooths the outline's outer edge. Tone edges and inner lines are smoothed in the shader over about a pixel. Try 2x on each pane. Its cost isn't measured.

## 5. Colour, marks and faces

- **Slot, not colour.** Store the slot number in CUSTOM1 and pass the palette as an array: 9 slots of 3 tones, 27 colours. Then one mesh serves every colour scheme, and the palette no longer multiplies the six-mesh cache that [more-than-four-bodies.md](more-than-four-bodies.md) flagged. Wound marks can test the slot, where today they compare colours. Don't put the slot in `COLOR`: vertex colours may be converted between colour spaces on the way.
- **The tone rule.** Style guide 3.2: shade about 20 L* darker and 12 degrees toward blue-violet, light about 15 L* lighter and warmer. Compute it once per palette in script, with an override per slot. Base colours don't change. The shade does, visibly, on every fighter.
- **The sheet.** One 1024 by 1024 image, 4 MB uncompressed, shared by everyone, against a 128 MB target for video memory (itself a guess). Marks are distance fields, so a small image keeps sharp edges when enlarged (C: Green). The palette colours them.
- **Faces.** Eyes, brows and mouths as cells on the sheet. An expression is a change of cell: no extra mesh, no extra pass. This **replaces** row 6 of section 3 in [blender-claude-pipeline.md](blender-claude-pipeline.md), which had small rigid face pieces. Art now asks for drawn expressions. A face takes at most one shadow shape, painted under the brow or chin.
- **Memory.** About 7,000 vertices a body. The new numbers add roughly 60 to 220 KB to today's 330 KB (G). The test's own channel is 16 bytes a vertex, about 110 KB a body. A second copy of the mesh for the outline would come on top, and the free first step avoids it.

**What keeps twelve fighters and the player-made ones alike:** one tone rule, one line rule and one sheet, plus a check that fails a body using a colour, width or mark from outside them.

## 6. The recipes in work terms

| | Built from | Needs new bodies? | Who | Tokens (G) |
| :-- | :-- | :-- | :-- | :-- |
| **Flat** | Bands and tone rule in the fighters' own shading file; shading from the outline's direction; light edge, not on skin; outline by height; 2x MSAA as a setting | No | Rendering, with Art's numbers | 0.5M to 1M |
| **Inked** | Flat, plus CUSTOM1 and CUSTOM2 (slot, shade bias, edge distances), the sheet, face cells, far-off rules, checks | Yes, to be worth it | Rendering; Art (sheet, edge lists); whoever builds bodies | 2M to 4M, then 0.2M to 0.5M a fighter |
| **Hand-painted** | Inked, plus a painted sheet per fighter for shade and light, hand-edited normals, stretch shapes per big move | Yes, with denser faces | Art, a modeller, Animation | 1M to 2M a fighter |

A week is about 110M tokens on the scale in `blender-claude-pipeline.md`. Hand-painted for all twelve would be 12M to 24M on top of Inked.

## 7. The test, for whoever runs it

Run on 2026-12-22 with a 90-degree turn, a degree a frame. **Still to do:** the light blow, the outline check, and Art's comparison with a drawing.

- **Subject:** Grist on today's body, with one arm crossing the trunk, so an inner line and a painted shadow both have work to do.
- **Treatments:** today, Flat, Inked. Inked gets six to ten marked edges, a chin shadow and one drawn face.
- **Sizes at 1440p:** 158 px (melee, 11 percent of the height), 202 px (the closest ordinary view, 14 percent) and 288 px (close-ups, 20 percent), from `camera_params.gd` at the default zoom setting. Add 46 px for the far read.
- **Backgrounds:** day sea and night city.
- **Motion:** a 60-degree turn over two seconds, and one light blow.
- **Pass:** Art's test beside a drawing; no strip of a limb changes tone in a single frame during the turn; still two draws a fighter; the outline check still shows no cracks.
- **Then** the look gate (ADR 0010).

## 8. Questions for Rendering, answered

From [cel-shading-check.md](../rendering/cel-shading-check.md), except the first, which the picture settled.

1. Does a tangent already square to `NORMAL` survive Compatibility's skinning? **No** (M, section 3).
2. Do CUSTOM1 and CUSTOM2 reach a skinned surface as CUSTOM0 does? Yes. CUSTOM1 did in the test (M). `OutlineBake` must carry their format through.
3. Is the missing `msaa` a choice? No, it's owed. It is set on each pane, and its cost isn't measured.
4. Can one band function serve both tiers? Yes, if it's the fighters' own, because the shared one also colours the ground and buildings.

## 9. What I couldn't confirm

- **The studio's own talk.** The handout's site didn't answer. What I cite comes from a long two-part interview with the team and the studio's own slides on lines. An automatic summary of the talk gives about two months of modelling a character; I haven't relied on it.
- **The 2024 talk on a toon-rendered action game.** I could read only its outline. It lists a special face shadow, without the method.
- **Locally Controllable Stylized Shading:** abstract only.
- **Only one held pose has been run in the engine**, on one fighter. Frame time isn't measured. Elsewhere on this page, "should work" still means it uses only features our shaders already use.

## Sources, by title

Read, in full or in the parts used:
- *Overview of renderers*, *Spatial shaders*, *Screen-reading shaders*, *Standard Material 3D*: Godot 4.7 documentation.
- *Add stencil support to spatial materials*: Godot pull request 80710, merged June 2025.
- *Guilty Gear Toon Line Control Techniques [ENG ver.]*: slides, ASW Academy.
- Z. Nishikawa, technical interview on *GUILTY GEAR Xrd -SIGN-*, parts 1 and 2, 4Gamer, July 2014 (in Japanese).
- J. Mitchell, M. Francke, D. Eng, *Illustrative Rendering in Team Fortress 2*, NPAR 2007.
- P. Barla, J. Thollot, L. Markosian, *X-Toon: An Extended Toon Shader*, NPAR 2006.
- *Unity Toon Shader* manual 0.12 (painted shadow position, highlight mask, outline width map).

Abstract, project page or search summary only:
- F. Cole and others, *Where Do People Draw Lines?*, SIGGRAPH 2008.
- J. A. Bærentzen and others, *Single-pass Wireframe Rendering*, SIGGRAPH 2006 sketch.
- C. Green, *Improved Alpha-Tested Magnification for Vector Textures and Special Effects*, SIGGRAPH 2007 course.
- H. Todo, K. Anjyo, W. Baxter, T. Igarashi, *Locally Controllable Stylized Shading*, SIGGRAPH 2007.
- J. C. Motomura, *GuiltyGearXrd's Art Style: The X Factor Between 2D and 3D*, GDC 2015.
- K. Tanaka, T. Komada, *3D Toon Rendering in 'Hi-Fi RUSH'*, GDC 2024.
