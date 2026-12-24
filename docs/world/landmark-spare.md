# A barred landmark is out of every blast and fall (World, 2026-11-02)

Legal's RL-242 (`docs/legal/review-log.md`), through the EP: "the barred landmarks are out of every blast and fall list, so the meteor, the block fall and any later area effect agree." The list is `WorldSettle.noTarget` (a data fact on the landmark in `data/biomes/settlements.json`; today only the hill chapel; a school, hospital or place of worship if one is ever added, as c09 bars them all). Nothing is visible: no shield, glow, marker or sound; the building simply takes no damage; the AI's landing choice still reads terrain and standing buildings only (RL-213 to RL-217), and the planner already kept the chapel off the aim list (RL-214).

**Where:** one condition in each place an area effect walks buildings: the meteor's blast (`DirArc._blast`), area damage (`WorldStructures.damageArea`: a beam, a power-up, any blast, a thrown wreck's burst), a brunt's splash on its neighbours (`WorldBrunt._splash`), and the crater's block fall (`WorldStructures.levelIn`, already in `crater-collapse`). A body meeting it and a shot's direct hit are ruled below.

**RL-243 (2026-11-02): the direct hit by a body is spared too**, where walls are not solid. Superseded for solid walls by RL-519 below.

**RL-519 (December 2026): where walls are solid (the meeting on, `data/fight/meet.json`, on in Orb's copies), an unaimed body hits it like any other building,** damage and collapse included: passing through walls that are otherwise solid reads as a glitch.

| What reaches it | Walls not solid | Walls solid |
| :--- | :--- | :--- |
| A sent body, unaimed: a launch, a knock-back's rush, a juggled body | passes as air | **hits it like any building** |
| The meteor (a staged move) passing through | passes | passes |
| Blasts (the meteor's, area damage, a shot's direct hit), splash, falls, the ground's paths | spared | spared |
| The planner, the computer, staged moves | never pick it | never pick it |

- One rule for the three ways a body meets a wall: `WorldBrunt.passes(S, b)`.
- **Nothing extra follows from it being that building:** its `building_fall` says `landmark: false`, so no mood beat or line marks it. People get clear as from any building.
- **A shot's direct hit** used to damage it (found 24 December 2026: eight charged shots took it down). It ends on the wall now and harms nothing.
- Check: `landmark_spare_check`.
