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

## How wide the picture is, for sizing craters

In body heights, on a 16:9 screen. The duel and split rows are sums from the camera's code. The Pile-On rows start from a staged reading at tier 1 (`co-op-passes.md`). The measured widths are in the next section. **They match these sums from 3 bh apart, but closer than that the picture is much tighter than these sums say.**

| View | Tier 1 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: |
| Duel, one view, up to about 8 apart | 15 | 17 | 18 |
| Duel, 12 apart | 18 | 20.5 | 22 |
| Duel, 16 apart | 22 | 25 | 27 |
| Duel, 20 apart | 26 | 29.5 | 32 |
| Pile-On, one shared screen, players up to 14 apart | 20 | 23 | 24 |
| Pile-On, your own PC | 15 to 18 | 17 to 20.5 | 18 to 22 |
| Half of an even split | 9 to 10.5 | 10 to 12 | 11 to 13 |

**The largest hole whose edges both show,** with the fighter in its middle and 1 to spare, as a radius at tier 3: 7.4 in a close duel, 9.2 at 12 apart, 10.4 on a shared Pile-On screen, 7.5 to 9.2 on your own PC in Pile-On, 4 to 5 in half a split.

**One edge is easier.** A duel's picture is centred between the two fighters, so the edge on the rival's side shows sooner: at tier 3, 3 apart, about 10 that way and 7 the other. The Executive Producer leans to one visible edge being enough, with a split not counted; the ruling is Game Design's.

## How wide the picture is in play (measured, 22 December)

For Game Design's crater edge test. Read from AI matches, one tier 1 duel, one tier 4 duel and one tier 4 Pile-On, so treat them as typical, not as limits. In body heights. "Usual" is the middle reading with 1 in 10 under and 1 in 10 over.

| | Usual | Middle at a gap of 3 to 8 | 8 to 16 | Over 16 | Whole range |
| :--- | :--- | ---: | ---: | ---: | :--- |
| Duel, tier 1 | 10.5 (10.5 to 17.5) | 17.5 | 17.8 | 27.5 | 10.2 to 30.3 |
| Duel, tier 4 | 12.8 (12.8 to 17.8) | 17.8 | 19.9 | 19.7 | 11.2 to 49.9 |
| Pile-On, tier 4, your own PC | 21.7 | - | - | - | 17.8 to 32.2 |
| Pile-On, tier 4, one shared screen | 24.4 (17.8 to 25.1) | - | - | - | 17.6 to 39.4 |

How much ground shows from a fighter to the picture's edge:

| | Toward the rival | Away from the rival |
| :--- | :--- | :--- |
| Duel, tier 1 | 5.6 (5.6 to 9.1) | 4.8 (4.8 to 6.5) |
| Duel, tier 4 | 6.8 (6.7 to 9.6) | 6.0 (5.9 to 8.1) |
| Pile-On, tier 4, your own PC | 10.1 (8.2 to 13.4) | 11.5 (8.3 to 13.5) |
| Pile-On, tier 4, one shared screen | 11.1 (8.0 to 15.4) | 12.6 (8.5 to 16.1) |

**What the sums above missed:** the camera comes in close when the fighters are brawling, and that's where a duel spends most of its time. So the largest hole whose edges both show in a close duel is a radius of about 4 at tier 1 and 5 at tier 4, not the 7.4 the sums gave for tier 3. Tier 3 wasn't measured. At 3 bh apart and over, the sums hold.

**So an edge more than about 6 bh from a fighter is usually off the picture in a close duel.** In a Pile-On it's about 10. When the screen is split, each half shows about half the width, and this table doesn't cover it.
