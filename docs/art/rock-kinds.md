# The eight kinds of rock

Art, 22 December 2026, for World and Rendering. The kinds are Research's ([planet-history.md](../research/planet-history.md)), in the order of `research/planet-gen/gen/rocks.mjs`. This is the look to build to. **A drawing, not the game:** the same tier 3 full hit (7.3 body heights in radius, 3 deep) in each, from the fight's own camera.

![The eight side by side](../../art/concepts/broken-ground/rock-kinds.png)

The colours and tells are data in [rock-kinds.json](../../art/concepts/broken-ground/rock-kinds.json); the drawing is `rockkinds.mjs` beside it.

| # | Rock | Base, light, dark | The one tell | Painted or built |
| :--- | :--- | :--- | :--- | :--- |
| 0 | Sea floor | teal `#47858c` `#74aaa8` `#2c5860` | Round pillows of mixed sizes under a smooth skin of mud | Painted |
| 1 | Lava field | near black `#38312e` `#5a4c45` `#1f1a19`, glow `#e2662b` | Thin wavy flows, a few glowing cracks; sharp clinker on the rim | Flows painted, spikes built |
| 2 | Rift | plum `#5e3552` `#7c4d6c` `#3c2036`, ash `#a95f4a` | Upright columns, one orange band | Painted, stumps built |
| 3 | Folded range | slate blue `#546199` `#97a3cc` `#343c68` | Beds bent into waves; slabs standing round the rim | Waves painted, slabs built |
| 4 | Worn range | bronze `#a8834c` `#cfaa6c` `#6e5330` | Thin sheets all leaning one way | Painted |
| 5 | Old high ground | pink `#d0a39d` `#f1d9d2` `#7d5a5a` | No beds: huge blocks, few cracks, coarse grain, round boulders | Painted, boulders built |
| 6 | Old sea bed | cream `#e9e4bd` `#f6f2d6` `#a49d77` | Flat beds that swell and pinch out, stepping down like stairs; hardly any joints | Steps built, lines painted |
| 7 | River and desert beds | rust red `#ab4122` `#e3a45a` `#62302c` | Two tall red cliffs with a pale band and a dark band | Two big steps built, their edges broken, with fallen rubble; bands painted |

## How to build it

- **The pattern is a function of height and distance along the wall**, so the far wall and the cut face show the same rock. Nothing is stored per point beyond the kind.
- **These are rock colours, not surface colours.** Soil, turf, sand and snow lie over rock as they do now. The kind shows where rock shows: cliffs, deep craters, bare tops.
- **Flat tones, lit and shaded by the usual rule** (15% toward `#fff4dc`, 30% toward `#0d0f18`, nothing below L 20).
- **If only one thing can be built first,** build the colours and the painted tell. The built pieces help, they don't carry it.

## Telling them apart

- **In colour:** every pair of base tones is at least 19 apart (CIEDE2000; about 2 is the smallest difference seen side by side).
- **Without red, green or blue** (the colour-vision matrices in the style guide): at least 11.8. The closest pair is lava and rift without green; glow and waves against upright columns settle it.
- **With no colour at all:** rift, folded range and river beds are much the same grey. Only the shape tells them apart there.
- I read "the reduced palette" as these colour-vision checks. If it means something else, say so.

## What doesn't work yet

- **Old sea bed** is so pale that its steps are faint.
- **Sea floor** is drawn dry. In the game it's under water, which will tint it toward the other blues.
- The pink and the plum are brighter than real rock, on purpose: grey rock passes for concrete.

## Fighters on this ground

The readability rule (body 15 or more from the ground; aura 20, or 14 under a colour-vision simulation) now runs over the eight rocks and three covers, at every sky key and mood: `node art/concepts/sky/ground-check.mjs`. It was Accessibility's ask ([ground-read.md](../accessibility/ground-read.md)). No colour was changed.

**Auras, the two in the build.** 15 of 88 rows are under the floor.

| Who | Vision | Where, worst over the day (noon beside) |
| :--- | :--- | :--- |
| Anti-hero | default | folded range 18.9 (18.9); snow 18.8 (29.7) |
| Anti-hero | protan, deutan | folded range 9.9 and 10.1 (10.4 and 11.0); snow 10.0 and 10.1 (clear at noon) |
| Protagonist | default | snow 17.2 (17.2) |
| Protagonist | protan | sea floor 10.5, old high ground 10.1, old sea bed 12.8, snow 2.3 |
| Protagonist | deutan | sea floor 13.6, old high ground 13.9, snow 1.3 |
| Protagonist | tritan | snow 9.0 |

- **No preset colour fixes all of it.** I searched each aura's own hue family against every ground, key and mood: the best under snow at dawn or night is 4.7 to 11.
- **At noon, three presets can be bettered:** Protagonist protan `#29b5c2` (15.0 from the worst ground) and deutan `#29c2b5` (16.5), Anti-hero deutan `#e085c2` (16.3, a pink). Not changed: they're under the floor again at dawn and night.
- **Nothing near the folded range's blue** clears the Anti-hero's protan aura and keeps the rocks apart.

**Rule: every aura has a dark outline (`#0a0d14`), at every zoom, on every quality setting and in every accessibility mode. Nobody removes, fades or thins it away.** On the grounds above, and under a bright sky, it is what separates an aura from what's behind it, because no colour can. It is rule 4 in [colour-vision.md](colour-vision.md).

**The build doesn't draw it yet** (read from the shader, 2026-12-22, not from a picture). The standing aura in `render/vfx/shaders/transform.gdshader` has a fill and a rim in the aura's own colour at 0.4 strength; only the fighter's body has the dark line. At 0.4, a flat estimate puts 76 of the 88 rows under the floor at the worst sky, and 48 at noon. So until the outline is drawn, the table above flatters what a player sees. The chosen glows (`render/vfx/look/`) weren't measured.

**Bodies.** 21 of 88 rows are under 15, most of them the Anti-hero's red (river beds 4.8 with typical sight). That is what the large pale piece on the torso is for.

## Under soil, plants and snow

How players will mostly meet the rock: the same tier 3 hit on three of the eight, with cover over it.

![Three rocks under cover](../../art/concepts/broken-ground/rock-covered.png)

- **The rock still reads at once,** because the cover is thin beside a hole 3 body heights deep.
- **The cover is bands by depth below the old surface,** a little uneven, painted over the rock's own pattern. Loose pieces and shrubs keep a cap of snow.
- **A stepped rock's edges must be broken.** The river beds' two steps wander in and out and up and down, with rubble across them, clefts that slant, and shade that turns smoothly round the wall. Straight steps looked like stacked boxes.
- **The cut face's lower edge is one broken line** taken from the hole's depth over a few body heights, not a copy of the steps behind it.
- **Weak:** the river beds' far wall is still the busiest of the eight. Scrub hardly shows from here.

## Stepped rock in the game

For World, **after the 26th.** The planet toy now breaks thin beds, tilted beds and thick ice in level steps, and the toy's version is accepted as it stands. These three notes are what should differ in the game, most important first (bh = body heights). Art read them off the toy's eight panels: worn range, folded range, lava field and thick ice, each at a full hit of tier 2 and tier 4.

**1. Tops no lighter than the usual lit tone.** The two ranges' tops were L* 76 to 81 against faces of 27 to 57, so a tier 4 hole was a stack of pale bars that fought the fighter.

- A top is the rock's base 15% toward `#fff4dc`, the lit rule above.
- It's never more than 20 L* above the base, and on the two ranges never over L* 70. The lit rule gives worn range `#b59462` (L* 63) and folded range `#6e77a3` (L* 51), both well inside.
- No pale upright patches on the tops.
- Pale rocks (old high ground, old sea bed) and ice take the lit rule and may stay pale.

**2. The lava field has to read as rock.** In the toy its even, repeating waves look like cloth or mud, and its orange upright dashes look like markers.

- Flat flows 0.8 to 1.5 bh thick, with ragged tops.
- Upright cooling cracks, unevenly spaced.
- No repeating wave.
- Orange only as connected, crooked cracks that widen downward.

**3. Broken ledge ends.** Plumb, square ends read as stacked shelves, thick ice most of all.

- Break each end into a slope or two small stairs over 0.5 to 1 bh. Old high ground takes stairs only: granite doesn't break on a slant.
- A step's end stops at least 1.5 bh from the end of the step above.
- The two sides of a hole never match.
- The slanted ends on the toy's folded range at tier 4 are the right idea.

## The throw

The target for the first milestone ([week-plan-2026-12-22.md](../ep/week-plan-2026-12-22.md)): a tier 3 throw along the ground. **A drawing, not the game.** He came from the left.

![The end of the skid](../../art/concepts/broken-ground/throw-folded-range.png)

![The whole skid, zoomed out](../../art/concepts/broken-ground/throw-folded-range-whole.png)

**The shape is [the-throw.md](../combat/the-throw.md) section 3,** drawn 30 long (real skids so far run 23 to 32):

| Where | Width x depth, body heights |
| :--- | :--- |
| The biggest you see, just past a scoop about one and a half times as wide | 4.8 x 1.5 |
| Where the trench ends | 3.0 x 0.9 |
| The last 4 | a thin furrow, then the heap past it |

**The pictures above and below are a little bigger than that** (5.1 x 1.6, the scoop twice as wide). Take these sizes at the next redraw.

The walls slope, so that no side reaches 45 degrees.

**What tells the direction,** in order of what carries it:

1. **The trench** narrowing and shallowing, then the step up into the furrow where he was only rolling.
2. **The heap** past the stop, 0.8 high (about half the trench's depth): ground rucked up, rock dragged into it.
3. **Torn plates** along the far edge, all rising the way he went, biggest round the scoop.
4. **Grit** still falling behind him: solid chips, long in the way they fly.
5. **Cracks, clods and fallen plates** painted on the near ground, duller than the fighter.

**The heap is the last word.** Nothing built stands past it: only a flat fan of chips and two cracks running ahead. Within five body heights of the stop nothing is taller than the heap, so plates, boulders and trees there are kept low. A tall slab past the heap said he went further.

**Plates are torn, not bent:** three straight pieces with a gap or two between them, teeth along the top, more torn toward the ends. A smooth curve reads as a fin.

**The same throw on old high ground under snow** (the idea holds without the waves):

![The throw under snow](../../art/concepts/broken-ground/throw-old-high-ground-snow.png)

![The throw under snow, zoomed out](../../art/concepts/broken-ground/throw-old-high-ground-snow-whole.png)

- **The trench, heap, plates and grit carry the direction on their own.** The rock only says where you are.
- **Granite breaks into chunks, not sheets:** thick blocks, snow caps, boulders thrown along the far edge.
- **Its cut face is unequal blocks** with dark seams and snow lodged in some. The sheet's even joints looked like a pavement at this length.
- **The snow is dim blue-grey here,** not white, so the fighter stays the brightest thing.

**For Rendering:**

- **The waves in the cut are what says folded range.** Soil and plants hide the rock almost everywhere else.
- **A heap on the fighters' line is solid down to the old ground level,** and the near ground is laid out from that level. Laid out from the top of the heap, it breaks into steps.
- **The near ground the eye sees lies well out toward the camera** and is magnified about two and a half times, so things painted there must be small and dull.
- **The fighter stays the brightest thing:** dim sky, muted ground, warm body on cool rock. The orange is a stand-in, not a fighter's colour.

**Still weak:**

- At the usual size the touch point is off the picture, so direction rests on the plates, grit and heap.
- Zoomed out, the scoop hardly shows as wider: width runs into the screen. The big plates round it are what make the start.
- The near ground is thin of detail when zoomed out.
- Under snow the heap is the palest part of the throw. Torn-up soil darkens it, but it reads less strongly than on turf.
