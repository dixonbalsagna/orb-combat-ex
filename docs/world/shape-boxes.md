# How far each drawn shape sits inside its box (World, 2026-12-19)

For ADR 0015's check ([rulings-2026-12-19.md](../design/rulings-2026-12-19.md) §7): collision is the sim's box, so a face drawn well inside it is an invisible wall. **Method:** `RenderShapes.parts` on every building of three medium planets (seeds 7, 11, 23; the four stage 1 parks applied), sampled up the box's height and compared with its sides, in true units. A walled fighter is held 37.5 units (half a fighter's height) off the box, so "short" below means a face more than 37.5 inside it. Numbers: [numbers.txt](runs/shape-boxes/numbers.txt).

## Read

**Nothing is short near the street** (the bottom three fighter heights), on any shape, on any face.

| Shape | Buildings (3 planets) | Short where | By how much |
| :--- | ---: | :--- | ---: |
| Ledger hall (a landmark) | 34 | each side, the top quarter (above about 2,550 units up) | 47 |
| Crown Tower (a landmark) | 33 | each side, the chamfer at the very top (2% of the height) | 46 |
| Stepped towers | 342 | the top tier, 2% of them | 38 at most |
| Every other shape (house, shop, slab, block, shaft, spire, chimney, warehouse, hall, clock tower) | about 9,000 | nowhere on the sides | 34 at most |

Front and back: only the village hall's roof (7% of its height) and a chimney's taper (4%), both at the top.

**The fix, if the stills show it** (Rendering's, `render/core/shapes.gd`): the ledger hall's top tier and the crown's chamfer are 0.86 of the width; **0.89 or more** brings both inside the margin. Stills are only needed for these two.

## The other way round: drawn, but no wall

- **Above the box:** spires, crowns, roof ridges and plant rise up to 15% of the height over the sim's top. A fighter flies through them.
- **Outside the box:** porches, shop awnings and thatch eaves stand out by up to 66 units.

## Before any city gets its own mix (stage 3)

Both archetypes in play use only the shapes above. The data also has **crane, mast, quay, chapel, terrace and shed**, which fill far less of their box (a crane is a post and a jib). If a city starts using them, each needs a footprint of its own parts, or to have no wall.
