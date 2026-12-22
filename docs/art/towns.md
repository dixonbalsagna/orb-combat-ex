# Towns built of their ground

Art, 22 December 2026, for World, Rendering and VFX. **Drawings only; nothing in the game does this yet.** One tier 3 hit (7.3 body heights in radius, 3 deep) lands with its edge under a house. Sizes are in body heights (bh).

![Folded range](../../art/concepts/broken-ground/town-folded-range.png)

![Old sea bed](../../art/concepts/broken-ground/town-old-sea-bed.png)

![Desert beds](../../art/concepts/broken-ground/town-desert-beds.png)

`node art/concepts/broken-ground/fightview.mjs <out> town` draws them; `node art/concepts/broken-ground/town-read.mjs` measures them. No new palette: walls use [rock-kinds.md](rock-kinds.md)'s tones, and "today's colours" are the three village looks in the build.

## Does local stone help?

**Yes, above the ground.** Each town says its planet at a glance, the desert one best: the same red course runs round every house as runs round the cliffs. Walls, footing and hole look like one place.

**No, inside the hole.** The rubble is the colour of the beds behind it. On the old sea bed the pile is nearly lost in either set of colours. On the folded range it's weak, and today's colours show it clearly. Paler broken faces, dark roof pieces and timbers help but don't cure it.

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
| A wall hanging down into the hole | The house keeps its height and its box runs down to the lowest ground under it (up to 4.3 bh on the round world) | A house stands only on ground it has. The footing is 0.5 bh deep, never more. What had no ground falls |
| The house lifted by the rim | It stands on the highest ground under its footprint, rim and heaps included | The height it was built at doesn't change. A rim stops 0.5 bh short of a wall |
| A clean, straight cut | A box, or a corner sheared off by hit points alone | Break in blocks: steps of 0.3 to 0.8 bh, no straight run over 1 bh, one crack 1 to 2 bh long |
| Nothing inside | Towers show rooms when cut; a house doesn't break open | One back wall, one floor slab 0.25 bh thick, darker than the outside. No people, no furniture |
| A roof on air | The roof goes with the box | It falls with its wall. The ridge beam and rafters may stick out up to 1.2 bh |
| Rubble the wrong colour | One grey-brown (`#6f675d`) on every planet | The house's own wall, roof and timber, broken faces paler |
| Rubble nowhere | The house sinks into its own footprint, even where that's a hole | It lies in the hole under where it stood, biggest at the bottom. No piece over 0.9, no pile over 1.2, so a fighter still reads |
| A sheer side under a house | The ground under a standing house is held out of the slumping | Once its footing is gone, that ground slumps like the rest |

**How much of a floor a house can lose** before it all comes down is Game Design's call. My eye says half.

## What each of you would need

- **World.** Per house: how much of its footprint the hole took, and where the edge runs under it. The height it was built at, kept. Its rock kind.
- **Rendering.** Stone courses as flat bands by hash (cheap, `building.gdshader`); village palettes by rock kind; a break in steps with the room behind it, which I guess can grow from the cut tower's rooms. The drawings give houses a thin dark edge; the build draws none, and own stone on own ground needs it or a clear step in tone.
- **VFX.** Falling blocks in the house's colours, hard-edged, landing as the pile above. No soft dust cloud.
