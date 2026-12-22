# Towns built of their ground

Art, 22 December 2026, for World, Rendering and VFX. **Drawings only; nothing in the game does this yet.** One tier 3 hit (7.3 body heights in radius, 3 deep) lands with its edge under a house. Sizes are in body heights (bh).

![Folded range](../../art/concepts/broken-ground/town-folded-range.png)

![Old sea bed](../../art/concepts/broken-ground/town-old-sea-bed.png)

![Desert beds](../../art/concepts/broken-ground/town-desert-beds.png)

`node art/concepts/broken-ground/fightview.mjs <out> town` draws them; `node art/concepts/broken-ground/town-read.mjs` measures them. No new palette: walls use [rock-kinds.md](rock-kinds.md)'s tones, and "today's colours" are the three village looks in the build.

## Does local stone help?

**Yes, above the ground.** Each town says its planet at a glance, the desert one best: the same red course runs round every house as runs round the cliffs. Walls, footing and hole look like one place.

**No, inside the hole.** Rubble the colour of the beds behind it is lost. So the pile doesn't follow the rock (EP, 22 December): it's mostly roof, timber and dark inner wall, with one block in ten of outer wall, and it stands two clear steps off the bed, darker or lighter, whichever reads. Walls and footings keep the ground's stone.

| The pile against what's behind it, own stone | Before | Redrawn |
| :--- | :--- | :--- |
| Folded range: middle step in lightness (L*), and the share of the pile at 20 or more | 14, 33% | 27, 69% |
| Old sea bed | 24, 56% | 36, 71% |
| Desert | 12, 35% | 29, 64% |

Darker reads on all three. Pale piles measured worse (middle step 10 to 11 on the folded range and in the desert).

**Fighters,** worst over every sky (floors: body 15; aura 20, or 14 in a colour-vision preset):

| Town | Own stone | Today's colours |
| :--- | :--- | :--- |
| Folded range | Bodies pass. Anti-hero's aura fails (9.9 to 18.9), as on the rock | Protagonist's aura fails for protan and tritan |
| Old sea bed | Protagonist's protan aura 12.8, just under | Four aura rows fail, down to 4.9 |
| Desert | Passes with typical sight. Anti-hero's body 0.9 in the worst simulated colour vision | Anti-hero's body fails (8.7, 5.6 simulated) |

- **The desert walls are the cliffs' pale bed, not the red.** Red walls put the Anti-hero's body at 4.8 with typical sight.
- **The dark outline round every aura stays** ([rock-kinds.md](rock-kinds.md)). The drawings have it; the build's standing aura doesn't yet.

## Where a hole meets a house

| Would look wrong | Today | Ruling |
| :--- | :--- | :--- |
| A wall hanging down into the hole | The house keeps its height and its box runs down to the lowest ground under it (up to 4.3 bh on the round world) | A house stands only on ground it has, and what had no ground falls. The footing is half a body height × √strength: 0.5 bh for a house, 1.1 for a low tower, 1.9 for a tall one |
| The house lifted by the rim | It stands on the highest ground under its footprint, rim and heaps included | The height it was built at doesn't change. A rim stops 0.5 bh short of a wall |
| A standing house on air | The hole's far edge can meet its feet | Where the hole passes in front, at least 0.5 bh of ground shows under the house (the drawings show about 0.8: surface, earth, then rock). Where it passes under, the house loses floor |
| A clean, straight cut | A box, or a corner sheared off by hit points alone | Break in blocks: steps of 0.3 to 0.8 bh, no straight run over 1 bh, one crack 1 to 2 bh long |
| Nothing inside | Towers show rooms when cut; a house doesn't break open | One back wall, one floor slab 0.25 bh thick, darker than the outside. No people, no furniture |
| A roof on air | The roof goes with the box | It falls with its wall. The ridge beam and rafters may stick out up to 1.2 bh |
| Rubble the wrong colour | One grey-brown (`#6f675d`) on every planet | Mostly roof, timber and dark inner wall, two clear steps off the bed behind it |
| Rubble nowhere | The house sinks into its own footprint, even where that's a hole | It lies in the hole under where it stood, biggest at the bottom. No block over 0.9 (a thin timber may be 1.3), no pile over 1.2, so a fighter still reads |
| A sheer side under a house | The ground under a standing house is held out of the slumping | Once its footing is gone, that ground slumps like the rest |

**How much floor a building can lose:** half, for every kind (Game Design, [rulings section 11](../design/rulings-2026-12-22.md), which also has damage and strength). The drawn house has lost about a quarter, so it stands.

## What each of you would need

- **World.** Per house: how much of its footprint the hole took, and where the edge runs under it. The height it was built at, kept. Its rock kind.
- **Rendering.** Stone courses as flat bands by hash (cheap, `building.gdshader`); village palettes by rock kind; a break in steps with the room behind it, which I guess can grow from the cut tower's rooms. The drawings give houses a thin dark edge; the build draws none, and own stone on own ground needs it or a clear step in tone.
- **VFX.** Falling blocks in the house's colours, hard-edged, landing as the pile above. No soft dust cloud.

## The other grounds: what a town is built of

**Words only, no drawings yet.** Walls and footings take the ground's own stone. The pile follows the rule above: roof, timber and inner wall, two clear steps off the bed. ★ marks the two I think would surprise Orb most.

| Ground | Walls, and the bed they come from | Roof | On every house, at the same height | Rubble |
| :--- | :--- | :--- | :--- | :--- |
| Worn range | Thin flat stones from the pale sheets (`#cfaa6c`) | One slope, tipped the way the rock leans | A band of stones set on the same slant, at sill height | Dark roof wedges and timber |
| Old high ground | A few huge blocks of the pink (`#d0a39d`) | One thick flat slab of the dark rock | One long pale beam stone over the doors, past both corners | The slab in big dark blocks, the beam snapped |
| ★ Lava field | Black blocks from the flows (`#5a4c45`), pale plaster inside | Steep plates of the darkest flow | One ember-orange course (`#e2662b`) at the knee | The pale insides showing against the black, and timber |
| ★ Rift | The columns stood on end side by side, plum (`#5e3552`): upright stripes, no courses | Flat, ash red (`#a95f4a`) | The column ends run on above the roof as a row of equal stubs | Columns lying like logs, ash roof, pale timber |
| Coast, on sea floor rock | Round pillow stones in pale mortar, teal (`#47858c`) | Low gable of the dark teal | A tide line: dark below it, plain stone above | Dark roof and timber |
| Sand over any rock | The stone under the sand; a wedge of drift against the same side | Flat, with a low parapet | Every window in one high narrow strip | Dark parapet blocks and timber |
| Ice over any rock | The stone under the ice | Steep, dark | A fringe of short pale ice teeth under the eaves | Dark roof, timber, a few pale ice blocks |
| Deep snow over any rock | The stone under the snow | Very steep, dark, a band of snow on it | The door half way up the wall, with block steps to it | Dark roof and timber on white |

**Why those two.** The rift town has a different outline from any other: upright walls and a crown of stubs. The lava town is black until a fight breaks it open and it's pale inside.

**Fighters** (the main wall tone, every sky): lava, rift and worn range walls pass for bodies and both auras. Old high ground's pink loses the Protagonist's aura for red-green colour blindness (10.1), and so does the coast's teal (10.5). The tones stay (EP, 22 December): the dark outline round every aura is the cure, and VFX has it written.

**For the game.** The bands, the tide line, the pillow stones and the window strip are paint. The rest are the leaning and pinched boxes `render/core/shapes.gd` already builds: the one-slope roof is a lean, the gables a pinch, the column stubs and the beam ends ornaments that don't collide. The drift wedge and the steps stand outside the wall, so they'd be ornaments too.

## Lava field and rift, drawn

Each town untouched, after one tier 3 hit (radius 7.3, 3 deep), and after one tier 4 hit instead (10.2, 4.3), on the same spot with the same camera. A house falls once half its floor is gone.

![Lava field](../../art/concepts/broken-ground/town-lava-field.png)

![Rift](../../art/concepts/broken-ground/town-rift.png)

`node art/concepts/broken-ground/fightview.mjs <out> tiers` draws them.

| Floor lost | Big house | Left house | Middle house |
| :--- | :--- | :--- | :--- |
| Tier 3 | 15 to 22%, breaks | none | none |
| Tier 4 | 83%, comes down | 11 to 25%, breaks | 26 to 40%, breaks |

(The two planets' holes differ a little at the edge.)

- **The lava town does what it was for.** Black outside; each house a fight opens shows a big pale room. After tier 4 there are three places to look.
- **Its pile** is pale plaster and timber: easy to see on the black, though the pieces that land in shadow still go (middle step 12 to 20 L*).
- **The rift town has its own outline.** Its broken houses show ash-red inside walls, or the break was dark on dark.
- **Its pile** is dark against the mauve beds (middle step 20 to 24; a pale pile measured worse, tier for tier).
- **Clinker** was left off the lava town's ground: its spikes read as stilts under the houses.
- **New shapes:** the rift's column stubs are ornaments above the roof. Its upright wall stripes and the lava course are paint.

