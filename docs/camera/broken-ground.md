# Can the camera frame broken ground? (Camera, 2026-12-21)

For the EP, on Game Design's canyons and rock craters. **From reading the code and doing the sums. Nothing has been run, and no such ground exists to look at yet.** 1 bh is a body height, 75 units. Sizes are at tier 1 with the standard split line unless a row says otherwise.

## The answer

| Case | Today | Verdict |
| :--- | :--- | :--- |
| **One at the top of a 16 bh drop, one at the foot** | Never in one picture. It splits once they're **7.9 bh** apart in height (5.3 at tier 4), and each half shows its own fighter | Works on one PC. **Fails over a network** |
| **One inside a crater, one outside** | One picture for any depth from 3 to 6 at tier 1. At tier 4 the deepest ones split. Once split, it joins again only under **4.8 bh** (2.7 at tier 4) | Works at tier 1. **Too eager to split at tier 4** |
| **The near wall or rim hides a fighter** | The ground can't. In front of the fighters' line it's drawn no higher than the sight line to the ground they stand on (`tile_fore`) | Works |
| **Loose slabs on the near rim** | Nothing holds those down. A 1 bh slab about 7 bh in front would hide most of a fighter standing behind it | **Would fail** |
| **Flying out over a cliff edge** | The half you're in sizes you by your height over the ground below. That jumps by 16 bh at the edge, so the picture pulls out by about a quarter | **A lurch.** Craters barely show it: 7% at 6 bh |

**The price of the hidden near wall:** you see a crater or a canyon as if it were cut open along the fight. Its near half is missing, and a dark band can still cross a crater there (`docs/rendering/open-picture-faults.md`). Deeper holes will show that more. It's a look question for Rendering and Art; the feet stay in sight.

## The smallest change for each

1. **A tighter fit for height (Camera, a few lines).** The one picture leaves 500 units of spare height round the pair. Ease that to 300 as they part in height, and level fights stay exactly as they are.

   | | Splits at, today | With the change | Joins under, today | With the change |
   | :--- | ---: | ---: | ---: | ---: |
   | Tier 1 | 7.9 bh | 10.5 | 4.8 | 7.4 |
   | Tier 4 | 5.3 bh | 7.9 | 2.7 | 5.4 |

   That keeps every crater up to 6 deep in one picture at any tier.

2. **Leave the 16 bh drop split on one PC.** One picture would draw the fighters at about 25 pixels on a 720p screen, and the split line is there to keep them at 40 or more. With change 1 and the player's own "later" split setting, 16 bh just fits at tier 1, at 29 pixels.

3. **Over a network, one question for Orb.** Each PC shows one picture, about 12 bh tall: 8 above your feet and 3.5 below. A rival at the foot of the drop is off it. Either the edge pointer is enough, or network play uses the "later" line for height only, with fighters at 29 pixels. **I'd start with the pointer** and let Orb play it.

4. **No standing pieces in front of the line (VFX and Rendering).** Slabs, blocks and heaved plates go behind the line or to the sides. Any in front lie under the sight line, which allows 0.03 of a unit of height for each unit of depth, so nearly flat. The ground cracks already keep to this (`crack_mesh.gd`).

5. **Ease the ground height the picture reads (Camera, a few lines).** It follows the ground below you over about a second, so crossing an edge back and forth doesn't pump the zoom.

## What I can't tell from the code

- **Whether the split flaps** when a fight goes over a canyon edge and back. It needs a drop to play on. If it does, it should stay split until both are at about the same level again.
- **The far wall.** One 16 bh high and 15 bh behind the fight reaches past the top of the picture, so there's no sky behind the fighters. Art should check they stand out against it.
- **A body thrown into depth, behind the line.** The rule that holds the ground down only covers the near side, so a rim between that body and the line could hide it.

**Before building:** a small check with a made-up 16 bh drop and a 6 bh crater, reading size, split, zoom step and feet. Then changes 1 and 5 go through the look gate with a side-by-side. Nothing here draws over a fighter, cuts or fades.
