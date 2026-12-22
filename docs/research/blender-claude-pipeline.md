# Blender with Claude: a character pipeline where fighter 12 matches fighter 1

Research & Prototyping, 2026-12-21. Paper only: nothing installed, nothing downloaded, no Godot or Blender run. Brief from the EP: Orb is considering a new director for 3D character modelling in Blender. Orb's three concerns:
- character design and clothing style are hard for them creatively;
- they want to be fully confident in an art direction before any model is made;
- the first four fighters must not differ in quality or style from the twelfth.

Orb's earlier question, from `docs/ep/vision.md`:

> Would a Blender workflow suit our purposes, or can we more reliably generate character 3d models the way we've been doing? I want higher quality character models than what we've been using, but I also want responsive, latency-free gameplay.

## In short

1. **Claude works best with Blender by writing scripts that Blender runs with no window** (`blender --background --python ...`). Every body and every piece of clothing is built from numbers in a file, by one shared generator. That is what keeps fighter 12 matching fighter 1: same code, same ranges, same checks. When the kit improves at fighter 7, all twelve are rebuilt from their files and checked again.
2. **A live link between Claude and an open Blender exists**:
   - Blender Lab's own connector, launched with Anthropic in April 2026;
   - a community add-on.

   Both need Blender's window open on the desktop. Our rule allows no windows except Tools' guarded launcher for pictures and benches, so the live link is not a team tool. It is only an option for Orb, if Orb ever wants to sit with Blender open, and it adds little that scripts don't.
3. **What still needs a human is taste, not labour.** Is the silhouette appealing? Does the costume say who they are? Is the face theirs? Our look is faceted low-poly at about 2,500 triangles, so it needs almost no sculpting. Orb's eye comes in at a few fixed gates. Hand edits are allowed only as recorded changes on the shared body, so they survive every rebuild.
4. **The fix for Orb's creative struggle is a way of choosing, not a tool.** Orb doesn't design from a blank page. Orb picks among generated options inside a clothing language, and sees all twelve fighters as grey shapes in one lineup before the first four are modelled. That lineup is what keeps the first four from crowding out the last eight. The character toy already showed that Orb enjoys choosing and mixing.
5. **Image-to-3D tools: not for the fighters.**
   - Quality: their dense, textured, unrigged meshes are the opposite of our look and of consistency.
   - Licences: the terms vary. One excludes the EU, the UK and South Korea, one has a revenue cap, and free plans may make our models public.
   - Our rules: Art's policy already says no to AI 3D meshes until Legal has read a tool's terms.

   Models scripted by Claude are AI-made content, and we disclose them as such.
6. **Blender's GPL doesn't reach the game.**
   - The models we export are ours.
   - Our Blender scripts must carry a GPL-compatible licence if they are shared. Keep them in their own folder, never shipped and never loaded by the game.
   - All of this is flagged for Legal (NEEDS FROM EP in the report).
7. **The order:**
   1. art direction lock;
   2. a grey-box spike on one fighter (I suggest Grist: approved look, already in the build, simplest parts);
   3. the four;
   4. the eight.

   Rough cost: about 10 to 20 percent of a week's tokens for the lock and the spike, and as much again for the four (section 5).
8. **Gameplay is untouched.** A model is render-only: it never touches the sim, so input latency doesn't change. Frame cost is held to today's budgets: 2,500 triangles, 32 bones and 2 draw calls a fighter. "Higher quality" means spending the same 2,500 triangles on designed forms instead of the stand-in's tubes.

---

## 0. Where we are today (the facts the plan builds on)

- **The bodies in the game are generated in code.** `render/anim/anim_rig.gd` builds every fighter from tapered tubes, one per bone, sized to about 2,500 triangles (`TRIS_TARGET`).
  - It is **rigid-skinned**: every vertex is on exactly one bone.
  - Colour comes from seven palette slots in the vertex colours (body, legs, arms, skin, gear, accent, hair). One mesh is built for each palette and cached.
  - The file says it plainly: "nothing is imported".
  - The approved looks of Grist and Loupe exist as concept sheets (`docs/art/launch-pair-look.md`). In the game they are still the stand-in figure in their colours.
- **The look is made by shaders, not by the mesh's normals.**
  - `fighter_body.gdshader` takes each face's normal from screen-space derivatives, so any mesh comes out faceted. The polygon layout is the style.
  - `OutlineBake` (`render/core/outline_bake.gd`) bakes three things into any mesh at load:
    - the outline's push direction and reach;
    - the vertex's bone, which sets the wound region;
    - the rest position, which keeps wound marks fixed in every pose.

  An imported body can go through the same bake unchanged.
- **The rig standard is written and partly built.**
  - Skeleton R1 has 22 core bones plus 5 extras, and every fighter shares one set of rest lengths.
  - R2 adds 19 slots for hair, tail and cable chains (`docs/animation/hair-and-tail.md`); it is not built.
  - The cap is 32 bones per fighter. One topology serves N build profiles. Sockets include 14 cosmetic attachment points (`docs/animation/pose-pipeline.md` 2.2 to 2.4, 2.8).
  - Joint limits live in `data/anim/joints.json`, enforced by `AnimJoints` and linted by `joint_scan`.
- **The fighter mesh rules are written.** `docs/art/style-guide.md` 5.1 and 9, and `docs/art/cosmetics-plan.md` 4, set:
  - 2,500 triangles near, 900 mid, 250 far;
  - at most 500 triangles of cosmetics;
  - merge-at-equip into one outlined mesh (2 draw calls);
  - palette slots, not textures;
  - smoothed outline normals;
  - flip-safe parts;
  - clearance volumes.
- **The character creator is coming.** The look profile (`docs/ep/proposals/look-profile-spec.md`) reserves `body`, `colours`, `face`, `hair`, `outfit` and `accessories`. Orb wants:
  - hairstyles whose changes stack with each transformation;
  - size upgrades;
  - custom fighters.

  **A base body, proportion sliders and a clothing kit are exactly what the creator needs too.** The consistency pipeline and the creator are one investment, not two.
- **Blender is not installed on this PC.** It is not on the path and there is no `Program Files\Blender Foundation` folder. Installing it is Orb's call.

## 1. How Claude can work with Blender

### 1.1 Two ways in

| | A. Scripts, no window (`blender --background`) | B. A live link to an open Blender (MCP) |
| :--- | :--- | :--- |
| **What it is** | Claude writes a Python script that uses Blender's own API (`bpy`). A Tools wrapper runs `blender --background --factory-startup --python build.py -- <args>`. Blender builds, checks and exports, then exits | An add-on inside a running Blender opens a local socket. Claude sends it Python or tool calls through MCP and sees the result |
| **Options** | Built into Blender; nothing extra | **Blender Lab's connector**: made by the Blender developers and launched with Anthropic on 2026-04-28. Anthropic's tutorial lists Blender 4.2 or later (some guides say 5.1; check when installing). It is set up for Claude Desktop and also works with Claude Code. **The community add-on** `mcp-for-blender` (formerly `blender-mcp`): GPL-3.0-or-later since v2.4.0 (MIT up to 2.3.4); socket on localhost:9876 with no authentication; it runs any Python and also connects to paid 3D generators and asset stores |
| **Window** | **None, ever.** It fits our headless rule as it stands | **Blender's interface must be open.** That breaks the team rule: windows only through Tools' guarded launcher, and only for picture capture and native benches (`docs/tools/window-launcher.md`) |
| **Strong at** | Repeatable builds, batches across twelve fighters, checks, export, rebuilding everyone when the kit changes | Talking over a model with a person who is looking at it; quick one-off edits; explaining a scene |
| **Weak at** | Claude sees only what it renders and reads back. Judging form takes a loop: build, render a still, look, adjust | Not repeatable unless the script is saved; edits live in an open session until saved; any code runs in the user's Blender (save first) |
| **Verdict** | **The pipeline** | **Not a team tool.** An option for Orb's own sittings if Orb wants it (an install, Orb's OK and Tools' rules first) |

### 1.2 What scripts can do well, and what needs a human hand

| Job | Scripted (Claude) | Notes |
| :--- | :--- | :--- |
| **Parametric bodies** (lengths, widths, bulk, head shape) | **Well** | Mesh building, mirror, bevel, solidify, boolean, shrinkwrap, and decimate for lower detail levels. Today's tube generator already shows the idea; Blender gives richer form tools |
| **Modular clothing and armour** | **Well**, if parts are made *from the body* (section 2.3) | Shells offset from regions of the body fit any build. Plates, pads and crowns sit on sockets |
| **Rigging** | **Well** | The skeleton is fixed (R1/R2). The script builds the armature from the same table the game uses, with identical names and rest positions |
| **Weights** | **Well, for our rigid style** | One bone per vertex, copied from the nearest body vertex (Blender's data transfer). Smooth weights can be scripted too (automatic weights), but they clash with the outline bake's rule that positions are never merged across bones (section 3) |
| **UVs** | **Not needed** | The look has no textures. Colour comes from palette slots, and `OutlineBake` writes its own second UV set |
| **Materials** | **Well** | The real material is the game's shader. Blender only marks each face's palette slot, plus a preview material that imitates the three bands for review stills |
| **Export to Godot** | **Well** | glTF is built in. I recommend our own small text format for the game and glTF only for viewing (section 2.5) |
| **Detail levels** | **Well** | The same parameters with fewer sides per ring give 900 and 250 triangles. They are consistent because they are generated, not hand-reduced |
| **Batch checks** | **Well** | Counts, names, ranges and measurements, plus flat silhouettes (best done in Node, section 2.6) |
| **Sculpting organic detail** | **Badly**, and mostly not needed | At 2,500 triangles there is little to sculpt. A face is about 10 pixels tall even at the closest play zoom; the cut-in portraits are 2D |
| **Silhouette appeal, costume taste, "is this them?"** | **No.** That's Orb's eye | Scripts can generate options and measure them. Only Orb can say yes |
| **Fine vertex pushing by a person** | Possible, as **recorded changes** | A person (Orb, a contributor) edits a copy of the shared body. The edit is saved as per-vertex offsets on the shared topology (a shape key), so it survives every rebuild and passes the same checks |

### 1.3 Our rules, applied to Blender

- **Headless by default.** Background mode only. No Blender window, no Blender GUI and no MCP session from any team session.
- **One wrapper, like Godot's.** Tools would build `tools/blender-run.sh` on the pattern of `tools/godot-run.sh`. It would:
  - pin the Blender version and check it;
  - use `--factory-startup` and point Blender's user config and scripts folders at the session's scratch, so Orb's own Blender settings are never touched (Blender's `BLENDER_USER_*` variables; to verify in the spike);
  - give every run a time limit, below-normal priority for long batches, the session tag, and stopping by own PID only.

  Blender processes count in the same per-session cap as Godot's.
- **Pictures.** Silhouette and lineup checks are drawn in Node from the exported data (no GPU, and they can run in CI). Review stills come from Blender's background render (to verify on Orb's PC), or from the game through the guarded window launcher, which already allows captures.
- **CI needs no Blender.** The game reads the committed export. CI checks it in Node, as it checks the rest of `data/`.

## 2. A consistency-first pipeline

```
fighter file (numbers) ──► base-body generator ──► body at the fighter's build
                                     │
kit files (parts, rules) ──► part generators ──► parts fitted to that body
                                     │
                    merge, slot colours, LODs ──► export (game format + glTF view)
                                     │
                          the checks (section 2.6) ──► lineup sheet ──► Orb's gate
```

### 2.1 One base body

- **One topology for every fighter, and for the creator's bodies:** the same vertices, in the same order, with the same parts.
- It is designed once in the art direction lock (section 5), at 2,000 to 2,200 triangles, leaving room for the fighter's own parts.
- It is built by a generator from a parameter file, never modelled freehand. That way a parameter change, or a person's recorded edit, lands on every fighter the same way.
- **The skeleton is the game's, not Blender's.** The generator builds the armature from the game's own bone table (R1, later R2), with the same names and rest positions. The game keeps building its own `Skeleton3D` in code. It takes only the mesh and each vertex's bone name, and binds by name. So no retargeting, and no fixing of Blender's bone orientations at import.
- **The body is modelled in the game's rest pose and units:** feet at y 0, facing +x, about 75 units to the top of the head (one body height), arms hanging as R1's rest has them.

### 2.2 Proportions as sliders, inside bands Animation can afford

`docs/animation/fighter-onboarding.md` 3 gives the rule:
- a fighter whose arm and leg lengths differ from R1's by **under about 10 percent** costs Animation nothing;
- **10 to 15 percent** costs about a day once, to scale the generated poses;
- **beyond that**, the fighter needs their own key sets.

So the proportion system splits in two:

| Slider kind | Examples | Cost | Band |
| :--- | :--- | :--- | :--- |
| **Bulk** (mesh only) | Shoulder width, chest depth, waist, thigh and arm thickness, hand size, head size and shape, neck | **Free for Animation**: bones don't move | Wide: Art's silhouette and value rules are the limit |
| **Length** (bones move) | Torso, upper arm, forearm, thigh, shin, neck | Free within ±10 percent; a one-off day for ±15 percent | Locked in the art direction |
| **Overall size** | Uniform scale | Free for drawing: poses are rotations and survive scale | The sim's reach and hit volumes are Game Design's and the sim's business, not the model's (Orb's size upgrades, 2026-11-30) |

**Bulk is free; limb length costs.** A heavy can be much bulkier without new animation work, and the Empress can be tall by scale. A strange build (four arms, digitigrade legs, a quadruped) is a new skeleton, outside the one-topology rule. That is the EP's call, and Animation estimates it in weeks.

### 2.3 A modular clothing and armour kit

Two kinds of part, as the rig already defines them (`docs/art/fighter-design-workflow.md` step 5, `cosmetics-plan.md` 4):

1. **Shells made from the body.** A jacket, a wrap, a sleeve, a skirt panel or boots are built from a *region of the body's own surface*: select the region, push it out by a thickness, cut the hem and panel lines, bevel, add the part's own edge loops. Every shell is made from the body at that fighter's build, so **any garment fits any build**, including a creator's body. Each shell vertex takes the bone of the nearest body vertex, which keeps the rigid style. A long hanging piece (coat tails, a mantle, a sash) uses the `x_` chain bones. There are at most 4 cosmetic chain bones a fighter.
2. **Rigid pieces on sockets or bones.** Plates, pads, a diadem, a back unit, collars and belts sit on the 14 `att_*` sockets or a named bone. Each part declares its slot, triangle count (at most 250, about 125 on average), palette slot, clearance volume and silhouette envelope. Art's limits already exist: nothing above the head's envelope at `att_head_top`, and flip-safe asymmetry.

**The clothing language** is where Orb's creative struggle gets help. Each shape key (today P circles, A wedge and blades, E wedges and sweeps, C squares and steps, with more as the twelve are set) gets a small **grammar**:
- hem shapes (round, notched, stepped, blade);
- panel counts;
- how plates overlap;
- bevel width;
- where the accent colour may go;
- which layers sit over which.

A generator turns a grammar plus a few picks into a garment on the base body. Orb's job becomes choosing among three or six generated variants and saying "more like this one". Variety comes from shape and layering. Consistency comes from shared bevels, panel sizes and facet density.

**Hair** belongs in the kit as parametric parts on the R2 hair chains. Orb's rule that each transformation step stacks on the one before (2026-12-01) is natural here: a level is the previous level's numbers plus a change (spike height, then sweep).

### 2.4 One shared material and cel setup

- **No textures.** Each face carries its palette slot: the seven slots of today, two cosmetic slots and the emissive mask (`style-guide.md` 5 item 3, `cosmetics-plan.md` 4). The game's `fighter_body` shader and the outline pass do the rest, so every fighter gets the same bands, rim, outline, wear and hit flash by construction.
- **Value and lane rules are data.** Art's colour-vision search and checks (`art/concepts/colour-vision/`) set each fighter's palette. The body file stores only slot ids, never colours.
- **The faceted look is set by polygon layout.** "Same quality" therefore means a shared **facet density**: mean edge length per body region, bevel width, smallest geometric feature (style guide: 4 percent of body height, smaller is a shader mark or nothing). These are style tokens in the kit file, the same for all twelve.
- **The high tier (ADR 0016, `docs/rendering/forward-plus-plan.md`).** Real sun shadows will fall on designed forms (collars, plates). The banded look holds, but self-shadowing on facets needs Rendering's check in the spike's stills.

### 2.5 The export the game reads

I recommend **our own small text file per body**, for example `data/art/bodies/<id>.json`, with Tools' schema beside it:
- per triangle: corner positions quantised to 1/100 unit, a palette slot and a bone name;
- per detail level, the same;
- sockets and clearance volumes.

At about 2,500 triangles this is about 150 to 250 KB of text. The game builds the `ArrayMesh` from it exactly as `AnimRig` builds today's (`SurfaceTool`, one bone per vertex), recolours it per palette and runs `OutlineBake`.

Why not import glTF straight into the game:
- **Content stays data** (CLAUDE.md). The file diffs as text, and it parks and lands like any other data file, whereas a binary file is skipped when a park is applied. CI's data job can check it in Node.
- **There are no import settings to drift.** Godot's glTF import standardises bone rests and has options that "can produce horrible results" when rest orientation matters (Godot docs). We don't use Blender's bones at all, so we don't need them.
- **The runtime stays as it is.** Only `AnimRig.mesh_for` changes, to read a body file.

glTF (`.glb`) is still exported beside it, for viewing in any tool and for the creator's tools later. The generator script and the fighter's parameter file are the source. The `.blend` file is only a convenience, kept in `art/` or not at all.

### 2.6 The checks, so fighter 12 matches fighter 1

Every check is a number, run in Node on the exported body file (no Blender, no GPU, CI-able). Each fighter's gate is all of them green plus Orb's look at the lineup.

| Check | Rule | Source of the rule |
| :--- | :--- | :--- |
| Triangles | Near at most 2,500 with cosmetics (body about 2,000, cosmetics at most 500); mid 900; far 250 | `style-guide.md` 9, `cosmetics-plan.md` 4 |
| Bones and names | At most 32; every name in R1/R2; rest positions match the fighter's build profile | `pose-pipeline.md` 2.2 |
| Rigid skin | Every vertex on exactly one bone | `pose-pipeline.md` 2.3, `OutlineBake` |
| Proportions | Bone lengths within ±10 percent of R1 (±15 percent with Animation's day); height in body heights | `fighter-onboarding.md` 3 |
| Silhouette distance (variety) | Flat black at 46 and 86 px, pose in play, side view: `1 - overlap` at least 0.620 from every other fighter (the launch pair's distance); a bystander in the lineup | `fighter-picks-round1.md` |
| Small sizes | Shape feature reads at 12 px; value feature at 5 px | `style-guide.md` 2 |
| Value and palette | Masses at L* 30 or less or 80 or more; about 60/30/10 area share of body, gear and accent, measured on the flat render; lane numbers from the colour-vision check | `style-guide.md` 2–3, `colour-vision.md` |
| Style tokens (consistency) | Facet density per region, bevel width, smallest feature and plate thickness inside the kit's shared bands; every part from a kit version the others also use | The kit file (new) |
| Clearance | No part's volume enters another's, or the body's capsules, in the pose set; `silhouette_lint` and the pose lint read the volumes | `cosmetics-plan.md` 4 |
| Rebuild | Running the build twice gives the same file (a pinned Blender version, quantised output) | Spike to verify |
| The lineup sheet | All fighters at one camera, one light, at 86, 46 and 12 px, and in the three simulated colour visions | Art's step 8 |

**The rule that makes the twelfth match the first:** a kit improvement is never just for the new fighter. It goes into the kit, every earlier fighter is rebuilt from their file, and the whole lineup is re-checked and shown to Orb. Hand-modelled pipelines drift because nobody goes back. A generated one can go back for the price of a batch.

## 3. How it meets our animation system, and what changes for Animation

**What stays the same:**
- poses (`data/anim/poses.json`, rotations in a proportion-free form);
- `joints.json` and `AnimJoints.enforce`;
- the IK, the contact solve, the ragdoll and the springs;
- the waves and `wave_gen`;
- every lint and gate (`anim_check`, `joint_scan --strict`, `silhouette_lint`, `socket_check`, `coverage`, `lead_scan`).

The body is still a rigid-skinned mesh on the same skeleton, so all of these read it as they read the stand-in. Nothing touches the sim's hash.

**What changes:**

| # | Change | Owner | Size |
| :--- | :--- | :--- | :--- |
| 1 | `AnimRig.mesh_for` reads a body file (by fighter, then by palette) instead of generating tubes; the stand-in stays as the fallback and the `--noanim`-style switch | Animation, Rendering reviews | Small (about a day, plus gates) |
| 2 | **R2 becomes real:** hair, tail and cable chains as bones, with the chain solver from `hair-and-tail.md` | Animation | As planned there (about 2 units) |
| 3 | **Bones per fighter, only if lengths differ.** Today `AnimRig`'s rest table is one static set for everyone. Lengths inside ±10 percent need nothing. Beyond that, the rest table becomes per-fighter: build profile, sockets, `reach.json` re-measured, the one-day scale in `wave_gen` | Animation | None inside the band; about a day per fighter at ±15 percent |
| 4 | **Capsules and clearance from the real body.** The self-collision-lite and the silhouette lint read capsules generated with the body instead of hand numbers | Animation (generator writes them) | Small |
| 5 | **Joint gaps.** Rigid parts open at the joints as they turn. The style rule is a collar, belt or cuff piece that hides each gap (`pose-pipeline.md` 2.3); the kit adds them by rule. Smooth bending at the shoulders and hips is possible, but it changes the outline bake's per-bone grouping and the wound regions. That is Rendering's work, and I don't recommend it for the four | Art (kit), Rendering if ever | None, if collars |
| 6 | **Faces and expressions.** No facial rig (`pose-pipeline.md`'s "deliberately not doing" list). Expressions are small rigid face pieces (brow, eye, mouth planes) on `head`, swapped by state as the regalia toggles are. The eight approved expressions stay as the 2D cut-in portraits | Art, Animation | Small per fighter |
| 7 | **Hands** stay a palm and one finger slab, one bone each | — | None |
| 8 | **A Blender path for poses** (`pose-pipeline.md` 6.1 B) becomes cheap, because the same armature is built anyway. Its exporter is a Blender script: same GPL note as section 6 | Animation, optional | About 20 h as planned |
| 9 | **New-body gates.** Each new body runs the full animation gate set, and the pair tests against every other fighter, before its look gate | Animation | As today (about half a day) |

One standing rule to keep: **joint limits stay human.** Each `shapes` row scales the ranges per fighter (a machine's wrists). The mesh never changes a limit.

## 4. Image-to-3D and other AI model tools

**Honest quality, for our purpose** (my reading of the tools' published output, not a test: this brief is paper only):
- They give dense, triangulated meshes, usually tens of thousands of triangles, with lighting and colour baked into a texture.
- Edge flow is messy, and hands and fingers are often fused.
- There is no skeleton, or an auto-rig to the tool's own skeleton.

Our look is the opposite: untextured, 2,500 faceted triangles, rigid on R1, palette slots. Turning such an output into one of ours means remeshing, splitting into parts, re-slotting colours and re-rigging. That is more work than generating from the kit, and each output comes back in a slightly different style, which **defeats the consistency Orb is asking for**.

**Licences differ, and the details matter** (as published; Legal reads the real terms before any use):

| Tool | Terms as reported | Problem for us |
| :--- | :--- | :--- |
| TRELLIS.2 (Microsoft) | Code and model under MIT per its README; some dependencies (NVIDIA rasterisers) under their own licences | Self-hosting means GPU setup and installs; dependency licences unread |
| Hunyuan3D 2.x (Tencent) | Tencent community licence; territory excludes the EU, the UK and South Korea; a user-count limit | A global store release |
| Stable Fast 3D (Stability) | Community licence; free commercial use under 1M USD revenue a year | A revenue cap |
| Meshy (hosted) | Free plan: output under CC BY 4.0. Paid plans: private, full commercial use | Hosted means uploading unreleased fighter art to a third party. A free plan's attribution licence, and any public gallery, clash with Orb's rule that work-in-progress character art is never public |
| Tripo (hosted) | Free-plan terms are inconsistent across its own pages; paid plans are commercial | Unclear terms |

**Legal and originality concerns:**
- **Training data is unknown**, and output can resemble existing work even from our own clean input. Our policy (`docs/art/ai-prompt-policy.md`, "When an output resembles something") applies to meshes as to pictures.
- **Art's policy table already says "3D meshes from AI tools: not yet"** until Legal reviews a tool's terms. I recommend keeping it so for fighters, and not asking Legal to review one unless a non-fighter use (props, rubble) makes a case.
- **The community Blender add-on links to these generators and to asset stores.** If it is ever used, those features stay off: our originality rule allows no third-party models or assets.
- **Bundled starter meshes.** Blender ships some starter bodies under permissive licences. We still build our own base from R1, so the provenance is one line: our generator.

**Where AI does belong:** Claude writing the generators, concept sheets as today, and generated variants inside the kit for Orb to choose from. The policy already says "procedural generators and the art they output: yes, the default" (one origin row per generator).

**Disclosure.** Bodies made by Claude-written generators are **AI-generated content that ships**:
- an `asset-origins.md` row per generator, and one per fighter body;
- the Steam AI-content disclosure;
- Orb's rule of upfront disclosure wherever the game is shown.

Nothing is to be called hand-made that isn't. If Orb or a contributor edits a body by hand, the record says what they changed.

## 5. The order, sizes and token costs

**Phase A. Lock the art direction** (Art and the stand-in lead; Legal pre-screens; Orb decides). Nothing is modelled before A is done.
1. **The twelve, as grey shapes.** Before designing four, block all twelve as flat silhouettes and simple masses. The other eight come from the templates in `docs/design/roster-twelve.md`, as placeholders, never decided characters. The four are then designed knowing the room they must leave, which answers "the first four must not crowd the last".
2. **A 3D style section for the creative rulebook** (Art and Animation own it, `docs/art/creative-rulebook.md`):
   - facet density;
   - bevels;
   - the proportion bands of 2.2 (with the heroic head-to-body ratio and its range);
   - hands;
   - faces at play size and in the cut-ins;
   - joint collars;
   - the clothing languages of 2.3;
   - what never appears (Legal's do-not-draw list).
3. **Clothing-language sheets.** Three to six generated variants per language on the stand-in's proportions, as SVG sheets made the way Art makes its sheets today. Orb picks and mixes. The stand-in holds Orb's taste record between sittings.
4. Orb's sittings: two or three, each a choice among a few options, never a blank page.

**Phase B. A grey-box spike on one fighter** (I suggest **Grist**: approved look, in the build, the simplest parts, and a direct before-and-after against today's stand-in). It runs:
1. installing Blender, with Orb's OK, a pinned long-term-support version, a checksum and a register row;
2. Tools' `blender-run.sh`;
3. the base-body generator, at the style tokens from A;
4. a few kit parts;
5. the body file, its schema and the Node checks;
6. `AnimRig` reading it, in a scratch tree;
7. every animation gate;
8. a native frame bench, through the window launcher's bench allowlist;
9. the side-by-side look gate against the reference build (ADR 0010).

**Exit:** grey Grist plays in the game with every gate green, at no worse frame time, and the build is byte-for-byte repeatable. The plumbing (steps 1, 2, 5, 6 and 7) doesn't depend on any design choice, so the EP could let it overlap Phase A to save calendar time. The style-bearing steps (3 and 4) wait for the lock.

**Phase C. The four** (Grist, Loupe, Empress Orza, Bolus), each through Art's existing steps 2 to 9, with the model built from the kit. Bolus and the Empress still need Orb's picks of a direction (`fighter-design-workflow.md` part 1). The Empress's mantle needs the chain solver. Then the eight, on the same kit, rebuilding the earlier fighters whenever the kit changes.

**Rough sizes.** These are estimates, to be re-sized after the spike: there is no 3D modelling history in this project to measure from. Token figures use Orb's own scale: a 2.3M-token job was about 2 percent of a week, so a week is roughly 110M tokens.

| Phase | Who | Calendar | Tokens (rough) | Share of a week |
| :--- | :--- | :--- | :--- | :--- |
| A. Direction lock | Art (3 rounds), stand-in (2 reviews), Legal (1 pre-screen), Orb (2 to 3 sittings) | 1 to 2 weeks, set by Orb's sittings | 4M to 8M | 4 to 7 percent |
| B. Grey-box spike | Tools (wrapper, install row), the modelling director or Research (generator, kit, checks), Animation and Rendering (reader, gates), Legal (rows) | 1 to 2 weeks | 7M to 12M | 6 to 11 percent |
| C. The four | Modelling (1.5M to 3M each), Animation (0.5M to 1.5M each), Legal (about 0.3M each), Orb (a sitting each) | 3 to 5 weeks, with picks in series | 10M to 20M | 9 to 18 percent |
| The eight | Same, with a mature kit | Over later phases | 12M to 24M | Spread out |

This page cost roughly 0.5M tokens: one session, no workflow.

**On a new director.** The volume is large: twelve bodies, about 128 outfit parts and 48 accessories in the cosmetics plan, the creator's parts later, and rebuilds whenever the kit changes. That supports a dedicated owner of the generators, the kit, the body files and the checks. Art keeps the direction, Animation the rig standard, Rendering the shader and the reader. The spike is a natural first job for that director. If the EP prefers to wait, Research can run the spike as a prototype in `research/`.

## 6. Blender is GPL: does it affect the game's output or licence?

**Flag for Legal.** My reading, not legal advice:

1. **What we make with Blender is ours.** The GNU GPL FAQ says a program's output is generally not covered by the program's licence. The exception is output that copies the program's own text or art. An exported body (our generator's numbers turned into triangles) contains no Blender code or art. Blender's own FAQ says the same of `.blend` files and renders. (blender.org refused our automated fetch, so this rests on the GNU FAQ and secondary summaries of Blender's FAQ. Legal should read Blender's page directly.)
2. **Our Blender scripts are the part GPL reaches.** Scripts that use Blender's Python API are treated by Blender as needing a GPL-compatible licence when shared or published. So:
   - keep every Blender script in **its own folder** (for example `tools/blender/` or `art/blender/`) with its own licence file and headers;
   - **never load them from the game** and never ship them;
   - nothing in `sim/`, `render/` or `data/` imports `bpy`.

   The licence register's rule "GPL: ask Legal" applies. The repo is all rights reserved today and Orb is weighing MIT. Either way, this folder would be the GPL exception.
3. **Other tools.** The game never links Blender, so its licence doesn't change. Blender itself is a development tool like Git (LR-016) and needs a register row; Legal confirms which GPL version applies to the binaries. A live-link add-on, if ever used, is dev-only (the community one is GPL-3.0-or-later). Animation's planned pose exporter already carries this note (`docs/legal/animation-data-rule.md` item 5).
4. **Records.** An `asset-origins.md` row per generator and per body. The AI disclosure category for each.

## Sources

- Godot docs:
  - "Retargeting 3D skeletons", the Rest Fixer options: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html
  - "Import configuration", the post-import script: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html
- GNU GPL FAQ, on output and plug-ins: https://www.gnu.org/licenses/gpl-faq.html
- Blender FAQ (refused our fetch; summarised from search results): https://www.blender.org/support/faq/
- Blender connector:
  - Anthropic Academy tutorial: https://academy.claude.com/tutorials/using-the-blender-connector-in-claude
  - Connector page: https://claude.com/connectors/blender
  - Blender Lab's MCP server (refused our fetch): https://www.blender.org/lab/mcp-server/
- Community add-on `mcp-for-blender`, README and licence: https://github.com/ahujasid/blender-mcp
- TRELLIS.2 README: https://github.com/microsoft/TRELLIS.2
- Meshy pricing and licence: https://docs.meshy.ai/en/webapp/pricing
- Secondary summaries of the Hunyuan3D, Stable Fast 3D and Tripo terms (to be checked by Legal against the primary licence texts):
  - https://trellis2.app/blog/trellis-2-vs-hunyuan-3d
  - https://www.pixazo.ai/blog/best-open-source-3d-model-generation-apis
  - https://www.tripo3d.ai/game-development/ip-security-cloud-ai-3d-workspaces-commercial-games
- Our own files: `render/anim/anim_rig.gd`, `render/anim/anim_body.gd`, `render/core/outline_bake.gd`, `docs/animation/pose-pipeline.md`, `docs/animation/fighter-onboarding.md`, `docs/animation/hair-and-tail.md`, `docs/art/style-guide.md`, `docs/art/fighter-design-workflow.md`, `docs/art/cosmetics-plan.md`, `docs/art/ai-prompt-policy.md`, `docs/art/fighter-picks-round1.md`, `docs/ep/proposals/look-profile-spec.md`, `docs/rendering/forward-plus-plan.md`, `research/engine-spike/notes/pipeline.md`.
