# The Style screen's catalogue: what the game can draw today (VFX, 2026-12-09)

A read for the EP of `docs/ep/proposals/style-screen-alpha.md` section 3. **Read, not run: no Godot, no pictures, no numbers measured.** Every cost below is a ranking from counting what each entry makes the shader do, never a reading.

**What I read.** The proposal (sections 2 and 3); the Look Profile spec (sections 4, 5, 7, 9); the shader on main (`render/vfx/look/shaders/energy_core.gdshaderinc`, `energy.gdshader`); the loader (`render/vfx/look/look_profile.gd`); the data (`data/look/energy-catalogue.json`, `energy-quality.json`, `look.json`, the presets); `docs/vfx/look-l3.md`; the toy's catalogue and its own shader (`prototype/energy-toy/index.html`, which is VFX's); `render/vfx/flash_registry.gd` for what counts as red. The red-range figures in the colour table come from the toy's own palette numbers, worked out by hand.

## The short answer

- **None of the 21 new shapes, movements and finishes draws today.** The shader draws codes 0 to 4, 6 and 7 for shapes, 0 to 4 and 6 for movements and 0, 1, 2, 4, 5, 8 for finishes. Any other code falls through to shell, "cling" and glow (lines 138, 397 and 432 say so). **So the catalogue rows must land after the shader branches, never before: a row with no branch draws a plain shell, silently.**
- **All 13 new colour sets draw today** as data. Eight of them pass through colours the shared limiter calls red (table below), and the shader does not yet apply that half of the spec's red rule.
- **All 21 are small shader changes:** 12 are a branch or a few lines in one place, 9 are small plus a helper or a clamp (marked *small+*). Nothing in the aura rows needs a new pass, a texture or a new input, except **float on a beam or a blast, which is L4's work and the one large item** (see the watch table). Shimmer and negative, held already, are the only ones that would need a picture of the frame.
- **Three things the page's guesses miss,** each with a fix of a few lines: (1) every new pattern that slides past a spot needs the two-a-second clamp that only rings and filaments have; (2) `near()` in the loader treats an unknown movement as "clings close" and would cut an orbit or a swarm at 60 units; (3) the fallback mechanism does not exist yet, and most of the page's guessed fallbacks cost the same as the entry, so they save nothing.
- **Recommended cut: 15 of the 21, all 13 colours, and 8 ready-made looks with Neon honeycomb in place of Ghost lattice.** Section 5.

## 1. One row per new entry

"Today" is always: does not draw as designed (falls to the default). **Class:** *small* = a branch or a few lines in `shape_of`, `behave` or `finish`, nothing else; *small+* = small, plus a helper or a clamp named in the reason; *large*; *not in the alpha*. **Fallback** is the page's guess, marked **holds** or **changed**. **Cut** is my recommendation (section 5). Codes are the toy's, and the catalogue file can keep them.

### Shapes (7)

| Entry | Class | Where and why | Fallback | Cut |
| :--- | :--- | :--- | :--- | :--- |
| glints (13) | small | `shape_of`. One cell lookup, no neighbour search, no noise: a star from a product of two distances. Its arms are thin, so give it a pixel floor as the sparks have, and add it to the grain table (`gk`) | sparks, **holds** | keep |
| drops (5) | small | `shape_of`. `parts()` already draws round motes (its comment says so): this is the sparks' branch with a streak of 0, cell 0.055, rad 0.2, and the same second search for the trail | sparks, **holds** (saves nothing: the cost is the same) | keep |
| chevrons (11) | small+ | `shape_of`. Analytic, no loops. Needs the sliding clamp (section 3): at the default speed its rows cross a spot about 3 times a second, over the limit already | rings, **holds** | keep |
| honeycomb (12) | small+ | `shape_of`. Analytic, no loops. Mesh lines are under a pixel wide at fight size: grain table and a pixel floor. Needs the clamp above speed 1 | shell, **changed to rings**: shell costs a 4-octave noise, more than the mesh does | keep |
| helix (10) | small+ | `shape_of`. Analytic. Strands 1.4 pixels: pixel floor. Needs the clamp at extreme speed plus Spin. `body` flag must cover the new movements | filaments, **changed to rings**: filaments costs two 4-octave noises, the dearest shape in the set after the cloud | keep |
| lattice (8) | small+ | `shape_of`, and `p` and the body's middle (`G_C`, already there) must be passed in. Two ring sets 6% apart: at fight size the rings are 2 to 4 pixels apart, so it aliases when the camera moves unless the grain table coarsens it. Needs a look at the door | rings, **holds** | defer |
| shards (9) | small+ | `shape_of`. Needs a Voronoi helper (new, our own code, not the toy's: the L3 rule, RL-292 to 295), a 3 by 3 search, the trail's second search, and the clamp | forms, **changed to sparks**: forms are not cheaper than a nine-cell search | defer |

### Movements (9)

| Entry | Class | Where and why | Fallback | Cut |
| :--- | :--- | :--- | :--- | :--- |
| breathe (12) | small | `behave`. A cling band whose radius swells: a few lines on `d` only | hug, **holds** (same cost) | keep |
| spiral (11) | small | `behave`. `q = (al + d * 2.2, d)`: two lines | ripple, **holds** (same cost) | keep |
| orbit (5) | small | `behave`. Needs the body's middle and radius, which the shader has as `G_C` and `G_R`. `near()` must learn it (section 3) | float, **changed to hug**: float puts a ring's forms over the head | keep |
| swarm (13) | small | `behave`. A knot circling `G_C`. Add it to the `body` flag, or a shell on this layer clings to the body | orbit, **holds** | keep |
| ascend (8) | small | `behave`, from `G_TOP`. Add to the `body` flag | rain, **holds** (it reverses the motion, but costs the same) | keep |
| implode (9) | small | `behave`. Three lines | ripple, **holds** | keep |
| rewind (10) | small | Run the clock backward (`-now`, `-then`) in `energy_at`. **Draw its echoes as the look's own trail,** not as the toy's second evaluation: the second evaluation doubles that layer, and does not follow the Trails slider. As the trail, the page's rule holds for free: echoes vanish at Low | ripple, **holds**, but it is not needed if the echo is the trail | keep, as the trail |
| stopgo (14) | small+ | Replace `now` and `then` by the stepped clock in `energy_at`. **The ease peaks at 3.75 times steady speed,** so rings, filaments, chevrons and bolts run through the 2-a-second limits at that peak (watch table) | breathe, **holds** | defer |
| wander (7) | small+ | `behave`, two noise reads. The toy forces Erratic up to 0.6; the game turns jitter off at Medium and Low and halves the sparks' search cost by doing so (`energy-quality.json`). At High, wander widens any sparks or drops layer's search | jump, **holds** | defer |

### Finishes (5; two held)

| Entry | Class | Where and why | Fallback | Cut |
| :--- | :--- | :--- | :--- | :--- |
| ember (9) | small | `finish`. Pure arithmetic: a cream heart (1, 0.85, 0.6) inside the colour. Under the compression and the 0.94 cap, so never white | glow, **holds** | keep |
| neon (11) | small | `finish`. A thin contour at m = 0.45. Over a gentle gradient the line is about 1 to 2 pixels at fight size; fine | ink, **holds** | keep |
| void (12) | small | `finish`. Dark energy plus a hash of star dots, 1 to 2 pixels at fight size | dark, **holds** | keep |
| crackle (3) | small+ | `finish`. Needs the Voronoi helper; the edge is under a pixel at fight size and needs a pixel width passed in; needs the clamp. Compute it once as the finish's own noise (as smoke does), so the trail does not search twice | glow, **holds** | defer |
| frost (10) | small+ | `finish`. Voronoi facets; the same helper and clamp. The pale colour needs checking on the snow and ice biomes (the halo floor helps) | glow, **holds** | defer |
| shimmer (6), negative (7) | not in the alpha | Both read a picture of the frame behind them. I agree with the page, and with the spec's L10 | none | out |

### Colours (13): all draw today as data

The red column is the share of the palette's own range that the shared limiter's `is_red` test calls red (`flash_registry.gd:150`: red above 0.55, green and blue each under 45% of it), before the shader's compression. The shader caps only the red *share* at 0.773. "Past the cap" is the share of the range where even that cap bites.

| Tier | Sets (red range; past the cap) |
| :--- | :--- |
| common | coral (43%; 0), ember (41%; 22%), rose (22%; 0), glacier (0), moon (0) |
| rare | molten (51%; 32%), riptide (26%; 9%), dusk (14%; 3%), venom (0) |
| exotic | spectrum (12%; 0), aurora (0), blacklight (0, but very dark: the halo floor carries it) |
| mythic | eclipse (23%; 14%; it also goes fully black at one end) |

On main, anomaly is already 2% red by this test. **The spec's second red clause ("never a colour the shared limiter calls red") is not in the shader.** Either add it (about three lines after the cap: pull red down to the larger of 0.55 and green or blue over 0.45; the red end of coral, ember, molten, rose and eclipse goes darker, not another hue) or drop the clause. That is Accessibility's and Orb's to say, not a catalogue question.

## 2. The nine "watch at the door" entries

| Entry | Verdict | What I read |
| :--- | :--- | :--- |
| stopgo | **Likely** | The toy steps at exactly 1.5 a second, eased over 0.4 of each step, so on its own it meets the limit. But the ease runs the pattern's clock 3.75 times faster at its peak. The clamps in `rings()` and the filaments multiply the clock, so they are 3.75 times over (7.5 bands a second) at the peak. Bolts redraw by the clock too: 2 a second becomes up to 7.5. Fix: divide each clamp by 3.75 on a stopgo layer. Paired with glints (the toy's own look) it is fine |
| rewind | **Likely** if ported as the toy has it, **unlikely** if drawn through the trail | The toy's echo is a second pass at +0.28 s and 0.45 power, whatever the Trails slider says, and it doubles the layer's cost. The game's trail is `uEcho`, tied to the slider and to the quality level (none at Low). Draw rewind's echoes as that trail and the page's expectation holds without change |
| void, dark | **Unlikely** | The aura is a quad 14 units behind the body, so a body is always in front of its own darkness (`energy.gdshader` line 40). A rival deeper than that is cut out (`uCut`). Darkness is capped at 0.93 by line 101, and the cover term cannot exceed 0.94 times 0.8. Dark already passes on main |
| arcs, crackle | arcs **unlikely**; crackle **likely**, for another reason | Arcs redraw at most twice a second, cross-faded (`bolts()`, `min(1.2 + spd * 0.6, 2.0)`): the black plasma look draws them now. Crackle is not lightning in the toy: it is fixed Voronoi cell edges that slide with the movement, never redrawn. Its risk is the sliding speed (1.5 to 3 cells a second at the default speed, 6 or more at Speed 3) and edges under a pixel wide: both are the clamp and the pixel width |
| anomaly, spectrum, eclipse, Colour drift up | **Unlikely** on drift; **likely** on Reduced motion, for every entry | The drift is built in: `Ev.x * now * 0.05`, Colour drift at most 1, so the palette input moves at most 0.05 a second. Eclipse turns its channels at up to twice that, anomaly three times, and the spec accepts that. Spatial colour range (Spread) is not limited by anything. The Reduced-motion hold is **not built** (`look-l3.md`: "does not reach the look yet", L14) |
| Vibrate at 1 | **Unlikely** | The toy's 57 and 51 are **radians** a second, not shakes: about 9 and 8 a second (the forms use 55, about 9). It is already under 12, by position only, 0.010 of a toy unit, under a pixel. The page's "about 50 a second" is a misreading. Cling forces Vibrate up to 0.5 |
| Size 3 with Reach 2 | **Unlikely** past one body height, **likely** to be cut by `near()` | The shader discards past 80 units and fades from 60 (`energy.gdshader` lines 72 and 98). But `near()` (`look_profile.gd:199`) shrinks the rectangle to 60 for looks it judges close, and an unknown movement code falls to its last branch, which says "clings". Orbit, swarm, ascend, implode and wander all go further. Make an unknown movement mean "not near" |
| float | **Unlikely** on an aura; **not testable yet** on a beam or a blast | The game draws auras only: its float is the head version. The toy's beam crest and blast crown (the fix for Orb's 2026-11-27 call) need a beam axis and a blast centre fed to the shader. That is L4, and the one large item here |
| sparks on azure | **Unlikely** to vanish | The fight-size floor (a soft glow at least 6 pixels wide, `halo` 0.6) is set at all three quality levels and does not depend on trails or jitter. It guarantees the glow, not that the sparks themselves read |

## 3. The three gaps

1. **The sliding clamp.** The spec's "bands past one spot, 2 a second" is enforced only in `rings()` and for filaments, and the toy clamps only rings (at 2.5). Each new pattern that slides (chevrons, honeycomb, helix, shards, crackle, frost) crosses a spot faster than 2 a second at speeds the sliders allow, chevrons and shards and crackle at the *default*. One helper, "spacing in, clamped speed out", used in six places. Points that drift (sparks, drops, glints) are not bands and are not clamped on main either.
2. **`near()`.** Add every new movement to it. Fail safe: a code it does not know means not near.
3. **The fallback mechanism.** `energy-quality.json` saves by layers, noise detail, trail and jitter. Nothing swaps an entry for its fallback, and `pack()` runs once, not per level. It is a small loader step (pack per level), but it is new. Only a few entries are dearer than their stand-in: shards, crackle, frost, and rewind and wander if ported the toy's way. For the rest the fallbacks are harmless and save nothing; I would still fill the field, since the schema wants it.

Also: the `body` flag in `shape_of` (the list of movements that float free of the body) must grow by ascend, wander and swarm, or a shell on those layers clings to the outline.

## 4. Cost risk by class (words only)

- **Colours:** free. A palette is four vectors a layer; the red clause, if added, is a few operations at the end.
- **Analytic shapes** (glints, chevrons, honeycomb, helix, lattice): no loops and no noise. Dearer than rings, much cheaper than the cloud, filaments or bolts. Their trail costs one more evaluation of a few operations. The lowest-risk class.
- **Grid-search shapes** (drops, shards): the cost class that L13 found dear (the sparks' search, half of the blue look at Medium). Drops cost what sparks do. Shards always look at nine cells, and again for the trail.
- **Voronoi finishes** (crackle, frost) on top of a Voronoi shape (shards): two nine-cell searches on one layer. The dearest combination in the catalogue.
- **Movements:** all a few operations, except wander (it re-widens the sparks' search at High) and rewind (twice a layer if ported as the toy has it).
- **Plain finishes** (ember, neon, void): arithmetic and one hash.
- **The real web risk is compile time, not frame time.** The look shader already takes 9 to 12 seconds to compile in Chrome under the capture cap (`look-l3.md`), and its comments say a loop with a fixed length makes it much worse. Every new loop (the Voronoi's 3 by 3, the sparks-style searches) must take its length from a uniform, as `uThree` and `uNear` do.
- **Layers multiply everything:** five at High, with the trail on, is up to ten evaluations a pixel. The 120-unit limit needs a cost per entry; the ranking above is the starting order, and Performance owns the numbers.

## 5. Recommended alpha cut

**Keep 15 of the 21; defer 6; keep all 13 colours.**

- **Shapes, keep 5:** glints, drops, chevrons, honeycomb, helix. **Defer** lattice (aliasing, to check at the door, and its only look needs Negative) and shards (the Voronoi helper).
- **Movements, keep 7:** breathe, spiral, orbit, swarm, ascend, implode, rewind (as the trail). **Defer** stopgo (it touches the clamp in five places) and wander (it fights the jitter ladder).
- **Finishes, keep 3:** ember, neon, void. **Defer** crackle and frost (the Voronoi helper, both). Shimmer and negative stay out.
- **Totals then:** 12 shapes, 13 movements, 9 finishes, 18 colours. Everything deferred is a second batch behind the same door test, and adding it back is one branch each plus the helper.
- **Ready-made looks: the page's eight cannot all be drawn.** The toy holds ten presets, not seven. Ghost lattice uses Negative, and its other layer uses shards: it cannot be drawn under this cut. Frost crown needs frost and Void swarm needs stopgo. **Use Blue jump-sparks, Black plasma waves, Golden cloud, Orb's first find, Corona, Halo script, Backward helix and Neon honeycomb.** Every entry those eight use is in the cut, and the cut's shader work lands before the rows.
- **Order:** the shader branches and the three gaps first (including `near()` and the clamp), the catalogue rows after, the door test on the 15 with the stopgo and wander rows left out. Reduced motion (L14) is a gate for every entry, not for these.

Deferred does not mean refused: no player's mix is blocked (Orb, 2026-12-01). These entries are simply not in the game yet.
