# Ground that breaks: what it means in a fight

Game Design, 21 December 2026. Stream 10 of [planet-and-ground.md](../ep/proposals/planet-and-ground.md). It fits the first cuts of World's [planet-with-bones.md](../world/planet-with-bones.md) and Art's [broken-ground.md](../art/broken-ground.md). Nothing here is built.

**In one paragraph.** A hit marks the ground by how hard it was and what the ground is made of. Tier 1 opens the soil and tier 3 reaches the rock, so the ground itself shows how far a fight has gone. What the broken ground does back is plain physics and the same for every fighter. A place that has been wrecked stays wrecked. It just stops getting deeper, so the fight on it can still be read.

**How to read the numbers.** 1 bh is a body height (75 units). *Worked out* means it follows from the energy model already in the game (`data/fight/power.json`, [power-scale.md](power-scale.md)) at half power. *First value* means mine, to be judged in the toy.

**One number for ground and buildings: force.** Force is landing speed over 900, squared, the scale Combat uses for every send. The same body, at the same force, meets everything on one ladder:

| Force | What gives |
| ---: | :--- |
| 0.7 | The skin (turf, or a street's paving) is through |
| 1 | A house |
| 5 | A low tower. **Bare rock opens** (*first value*); below this it only cracks |
| 12 | A street's road base is through |
| 15 | A tall tower |
| 18 | The soil is through: the first rock under it |
| 36 | The second bed of that rock |

| A straight-down send at | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| Quarter share (a grab's slam) | 1.6 | 3.1 | 6.0 | 12 |
| Half share (a launch) | 3.1 | 6.2 | 12 | 24 |
| Full share (a full-power hit) | 6.3 | 12 | 24 | 47 |
| Signature or finisher (nine times) | 57 | 112 | 217 | 424 |

Combat's [blows-on-ground.md](../combat/blows-on-ground.md) gives every blow's force where it lands, its angle and what touches. §1.1 follows its shares. **A mark is sized by the force it lands with,** not the force it left with.

## 1. The ladder

### 1.1 On plain soil, by blow and tier

Craters are **radius x depth, in bh**, for a straight-down landing at launch speed. A shallow landing makes a trench instead.

| What lands | Tier 1 | Tier 2 | Tier 3 | Tier 4 | From |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Light blow,** thrown within 1 bh of the ground | Scuff, 0.5 wide | 0.7 | 1 | 1.4 | First value. Paint and dust, never a hole |
| **Heavy blow,** same | Cracks underfoot, 1 | 1.4 | 2 | 2.7 | First value. Paint and a few loose pieces, never a hole |
| **Plain slam** (Pile-On's, and the down strike) | 1.2 x 0.4 | 1.7 x 0.6 | 2.4 x 0.8 | 3.4 x 1.1 | Worked out, an eighth share |
| **Slam** (a grab's throw or slam, the brawl's spike, a slam charged to level 1) | 1.7 x 0.6 | 2.4 x 0.8 | 3.4 x 1.2 | 4.8 x 1.6 | Worked out, a quarter share |
| **Launch landing** (a lit launcher, a clean heavy's send, a slam charged to level 2) | 2.5 x 0.8 | 3.4 x 1.2 | 4.8 x 1.6 | 6.7 x 2.3 | Worked out, half share |
| **Full-power hit** (a full B, a charge at level 3, a break) | 3.5 x 1.2 | 4.9 x 1.7 | 6.8 x 2.3 | 9.5 x 3.2 | Worked out, full share |
| **Trench** of a full send that lands shallow | §1.9 | §1.9 | §1.9 | §1.9 | One list, [Combat's table](../combat/the-throw.md#3-the-best-landing-and-skid) |
| **Beam,** full: cut width x depth | 2.1 x 0.5 | 2.8 x 0.9 | 4.3 x 1.4 | 5 x 2 | To try: a tenth wider than the beam itself, which is 1.9, 2.5, 3.9 and 4.5 wide by tier (Combat's); deeper by tier (mine) |
| **Beam,** quick: the same | 1.3 x 0.25 | 1.3 x 0.45 | 1.3 x 0.7 | 1.3 x 1 | The same rule. A quick beam is 1.2 wide at every tier |
| **Beam's burn,** full: width on the surface | 9 | 13 | 18 | 25 | Worked out. The scorch stays much wider than the cut |
| **Heavy clash** near the ground | 1.8 x 0.6 | 2.2 x 0.8 | 2.6 x 0.9 | 2.9 x 1 | Combat's force. A dish that fades with height |
| **Two beams bursting** near the ground | 6 x 2 | 9 x 3.1 | 12 x 4.1 | 15 x 5 | Combat's force. Rare, so it counts as a signature in §3.3 |
| **Signature or finisher** | 10 x 3.5 | 15 x 5 | 22 x 6 | 36 x 6 | Worked out, nine times the energy; stopped at 6 deep (§3.3) |
| **Powering up on the ground** | 2.1 x 0.5 | 6.5 x 1.4 | 12 x 2.7 | 20 x 4.3 | In the game today |

- **From a grab's slam up, soil takes its new shape** (§1.4): narrower, with a torn edge. Plain slams and clashes keep the soft, smooth dish. *A proposal until Orb has seen the toy.*
- **The marks differ in kind** (the plan's rule). A stomp cracks outward from the feet. A slam makes a round bowl. A thrown body makes a trench. A beam makes a long, straight, burnt cut and no bowl. Feet pushed back along the ground leave two scuffed lines (§1.9). The kind of touch decides, not only the force: a tier-4 stomp is over 5 and still only cracks rock. §1.5 shows all four on rock, §1.6 on a street.
- **Light and heavy blows never dig.** They are most of a fight's blows, and Orb asked for craters tuned "way down for most impacts", with the largest saved for special attacks and big, telegraphed sends.

### 1.2 Does tier 1 leave room to grow?

Orb: fighters should "unleash more environment destruction as they power up through transformations".

By size, only partly. A tier-4 crater is 2.7 times as wide as a tier-1 one, but the tier-1 full hit is already 7 bh across, two thirds of the picture in a close brawl (10.5 wide, measured). Two answers:

1. **Growth in kind (ruled).** Each tier unlocks a new thing the ground does (§1.3). This carries the escalation even where sizes look alike.
2. **A smaller tier 1 (to try).** The crater's radius takes a share by tier: **0.7, 0.8, 0.9, 1**. A full hit then goes 2.5, 3.9, 6.1, 9.5 bh: nearly four times from first tier to last. Only the hole changes; speed, distance and damage don't. Show Orb both, side by side, in the joined toy. Soil's narrower holes already leave tier 1 more room, so this matters less than it did.

**A fault to fix with it.** Pile-On's slam always drives a body down at 2,000 whatever the tier, and the energy model no longer adds the tier afterwards. So its crater is **4.7 x 1.0 bh at tier 1 and at tier 4** (`sim/core/juggle.gd`, `_slam`). The brawl's spike has the same shape (`sim/director/brawl.gd`, at 1,800). **Ruling:** both take their crater from the energy model like every other blow. A plain slam takes an eighth (**1.2, 1.7, 2.4, 3.4 bh**) and each charge level doubles it: a quarter, a half, the full hit. The brawl's spike takes a quarter, because it ends a brawl and comes once in a while (Combat's). The slam's speed stays. This also makes Pile-On's ground last (§3).

### 1.3 What each tier reaches

World's column, from the top: a skin (turf, crust), a loose layer (soil, sand), then rock in beds.

| Tier | A full hit goes down | It reaches | New at this tier |
| ---: | ---: | :--- | :--- |
| 1 | 1.2 bh | Through the skin, into the soil | The surface breaks: turf peels, paving tilts, sand sprays |
| 2 | 1.7 bh | Deep in the soil | Cracks run out past the hole. Trees near the edge fall |
| 3 | 2.3 bh | **The first rock** | Slabs stand up. A steep slope can let go |
| 4 | 3.2 bh | **About 1 bh into the rock** | A second bed shows. Long cracks join nearby craters. A ridge is notched, a cliff comes down |
| Signature | 3.5 to 6 bh | Rock at any tier | The place's own version of the signature |

**The ask of World's data:** on ordinary ground, skin and loose layer together about **2 bh deep (150 units)**, and beds in the rock about **60 units** thick, which is also Art's band. The table then comes true by itself, with no rule about tiers. Thin soil on a ridge shows rock at tier 1 and deep desert sand hides it from all but a signature. Both are right.

### 1.4 By kind of ground

These are today's look classes; World's 24 materials each point at one. Combat's factors ([biomes.md](../combat/biomes.md) §4.3, `data/biomes/craters.json`, off today), shown as the full-power hit after the ground has settled. Other blows scale the same way. **Hard ground** (rock, paving, frozen soil, cooled lava) is in the narrower, deeper shape of §1.5, with the same amount of ground gone. It's a proposal until Orb has seen the toy.

| Ground | Tier 1 | Tier 4 | What the player sees |
| :--- | :--- | :--- | :--- |
| Soil, turf, forest floor | 3.5 x 1.2 | 9.5 x 3.2 | One torn edge under the turf, then fallen soil; trees near the rim lean out |
| Paving (a street, §1.6) | 4.6 x 1.6 | 12.4 x 4.4 | Tilted slabs. Lane lines break with their slab |
| Rock | 3.8 x 1.6 | 10.2 x 4.3 | A star of cracks, blocks, clear layers in stepped walls |
| Sand | 3.5 x 1.1 | 9.5 x 2.9 | A soft cone, no edge; the walls slide at once, and slid sand lies far past it |
| Snow | 3.5 x 1.3 | 9.5 x 3.6 | Narrow, deep and clean-edged; powder |
| Ice | 3.5 x 0.5 | 9.5 x 2.6 | A broken edge, tipped plates, long cracks far past it. Sea ice breaks through to water |
| Frozen soil | 4.0 x 1.7 | 11 x 4.5 | Big flat plates |
| Mud | 3.5 x 0.6 | 9.5 x 1.5 | Closes in on itself and stands in water |
| Ash | 3.5 x 1.1 | 9.5 x 2.9 | A soft cone, like sand, and a cloud |
| Cooled lava | 4.0 x 1.5 | 11 x 4.2 | Crust plates, glowing seams for 8 s |
| Shingle | 3.5 x 1.1 | 9.5 x 2.9 | Like sand, but it rattles; fills near the sea |
| Rubble | 3.5 x 1.1 | 9.5 x 2.9 | Like sand, in lumps; the ground under it shows |

**Soil gets one torn edge, then a slope.** *A proposal until Orb has seen the toy.* From the fight's low view a wide, smooth bowl doesn't read as a hole. Art drew it at three sizes ([broken-ground.md](../art/broken-ground.md)): 14.6 and 13.2 bh in radius don't read at tier 4, and **9.5 does,** because turf shows round it on three sides. Full hits:

| | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | :--- | :--- | :--- | :--- |
| Radius x depth | 3.5 x 1.2 | 4.9 x 1.7 | 6.8 x 2.3 | 9.5 x 3.2 |
| **Steep edge,** just under the turf | 0.45 | 0.6 | 0.85, in two steps | 1.2, in two steps |
| **Fallen soil** below it | 25°, easing at the floor | the same | the same | the same |
| Flat middle, about, across | 3 | 4 | 4 | 7 |

- **In the data, one number changes:** soil's radius factor, 1 to **0.65**, the same as sand's. Its depth stays as it is in the game's data, and so does the limit that buries a body.
- **All four tiers come down together.** With only tier 4 at 9.5, it would be no wider than tier 3, and a hole has to grow with every tier.
- **3.2 deep, not 3.9:** the fallen soil keeps its 25° slope, soil stays softer than rock (4.3), and a skid rides out.
- **Any other blow with this shape:** the edge is three eighths of the hole's depth. It stands at about 70°.
- **No step is over 0.8.** A taller edge breaks into two, with a block of turf slipped halfway down and about 1 bh of flat between. So getting out stays one move.
- **How it differs from rock:** about as wide, but only three quarters as deep. It has one ragged edge near the top, then a long soft slope with clods and turf lying on it. Rock steps all the way down.
- **Torn turf and thrown clods lie out to the old width,** about 1.4 times the radius. That's a look only, and nothing is dug there.
- **Where it reaches the rock** (tiers 3 and 4), the floor shows flat beds, and the fallen soil runs out over them.
- **The price:** a long duel leaves rougher ground (§3.1).

**The other soft grounds:**
- **Sand: narrower, with walls that slide** (this replaces the wide bowl). At 19 bh in radius the tier-4 hole never had an edge on screen, and Art's picture of it is flat stripes. By tier: **3.5 x 1.1, 4.9 x 1.5, 6.8 x 2.1, 9.5 x 2.9.**
  - **The walls slide to 30°** in the first second and stop there. That's sand's own resting slope and under the 45° limit below, so a skid still rides up and out. No hard edge.
  - **The width goes into the slide.** Loosened sand with its ripples shaken flat lies out to about 1.8 times the radius (17 bh at tier 4). It's a look only, nothing is dug there, and it keeps sand the widest mark of all.
  - **Shallower than soil,** because some of the sand runs back in.
  - **Still softer than rock:** two thirds as deep at tier 4, one smooth slope, no steps, no blocks.
- **Ash, shingle and rubble:** the same sizes and slopes as sand. They had the same trouble.
- **Glacier ice: yes, it changes too,** to **3.5 x 0.5, 4.9 x 1.3, 6.8 x 1.8, 9.5 x 2.6.** Its edge is broken and upright, in steps of 0.8 at most, with plates tipped along it. Its long cracks still run out to the old 14.6 bh and past. A hole in lake ice takes the same radius, and it already reads.
  - **The 0.8 stays at tiers 3 and 4, and it's there for play** (asked 22 December: may it be 1.3?). A step of 1.3 is taller than the fighter. Pushing sideways, they rise 0.8 in 8 ticks with the step pose; 1.3 would take 13 with their legs inside the ice, or pop up in one tick as today. That breaks "getting out is one push" (§3.3).
  - **A slide isn't what rules it out.** Today any upright step ends a slide, 0.8 included. Once a slide reads its wall over two body heights, a clean 1.3 would let it through. But a rise of 1.5 at once is a wall, and ice has tipped plates and older edges lying on its steps, so many would end slides.
  - **Two big ledges, as Art drew, with no step over 0.8:** put the steps in pairs. **One ledge is a step of 0.5 over one of 0.8, with a narrow lip between** (about half a body wide, a cell or two), **then at least 2 bh of flat.** Two of those make tier 4's 2.6. Tier 3's 1.8 is one pair and a single 0.5. From the fight's low view each pair should read as one tall broken face (Art's to judge in the toy). Uneven is right: the lip can come and go along the edge.
  - **Tier 1 is 0.5 deep in thick ice, not 0.9** (22 December). It's the first step alone, so every tier still goes deeper than the last, and 1.3 would make tier 1 as deep as tier 2. Thick ice at tier 1 is mostly cracks and plates anyway. **The blow's own number stays at 0.9 in the data:** that isn't enough to break the second step, so 0.5 is what comes out, and another full hit on the same spot opens it to 1.3.
- **Mud:** the same radius as sand, as shallow as before, no edge. It reads by the shoreline of the water standing in it, so that has to be on screen.
- **Snow:** comes down with soil, to **3.5 x 1.3, 4.9 x 1.8, 6.8 x 2.6, 9.5 x 3.6.** It takes a clean edge as tall as soil's, with smooth snow below it and no clods.

**The edge test, for every ground.** A fighter stands in the middle of their own full-power hole with the rival close by, 3 bh away, in one shared picture. **Is the hole's edge in the picture on the rival's side?** One edge is enough.

How far the picture reaches that way, with the rival 3 bh off or more: **about 10 bh in a duel at tier 3,** and about 7 the other way, because the picture is centred between the two fighters. In Pile-On on your own PC it's about 10 too. Camera's sums, and its readings from played matches agree ([broken-ground.md](../camera/broken-ground.md), 22 December; tier 3 not measured). Closer than 3 bh the picture is much tighter: see the inside test below.

| | Tiers 1 to 3 | Tier 4 |
| :--- | :--- | :--- |
| Soil, snow, sand, ash, shingle, rubble, ice, mud | Pass (up to 6.8) | Pass, just (9.5) |
| Rock, street, frozen soil, cooled lava | Pass (up to 8.9) | **May fail** (10 to 12). A stepped wall 4 bh tall stands behind the fighter |

- **Only hard ground at tier 4 may fail,** because its stepped wall shows the hole by itself. A signature may too, on any ground: it's rare, and 3 to 6 deep.
- **Measured, and the sizes stay.** The picture doesn't reach further than 10 at tier 4, so soil and snow don't go back up.
- **A split screen is left out of the test.** Each half is only 10 to 12 wide, so no tier-3 hole would pass.

**The inside test, for a close brawl (new, 22 December).** A duel spends most of its time closer than 3 bh. There the picture shows only 5.6 bh of ground toward the rival at tier 1 and 6.8 at tier 4, and 4.8 and 6.0 the other way. So from tier 3 a full hit is wider than the picture, and **that stays:** a hole bigger than the brawl is what power should look like, and the picture opens up again as they part. But the hole then has to show from the inside:
- **The ground starts to rise within 4.5 bh of the middle, on every ground at every tier,** by a slope or by its lowest ledge. Then some of it shows on both sides of the fighters.
- **Soil does already** (3.5 at tier 4), and sand just does (4.5).
- **Rock, street, frozen soil and lava:** the lowest ledge stands there. The page only said the floor is at least 3 bh across, so a tier-4 hole could have had 6 bh of flat floor each way.
- **Mud:** the edge of its standing water lies within 4.5, since that's all that shows it.
- **The far wall, behind the fighters, does the rest:** its layers, and a lit edge along its top. It's there however tight the picture is.

**Orb's ramp has to survive the edge.** By World's record of Orb's brief, a fighter who skids up the side of a crater like a ramp leaves the lip and flies on ([ground-contact.md](../world/ground-contact.md)). Today the game stops a skidding body at anything steeper than 45°, measured over one step of its slide, so soil's edge would turn every ramp into a wall. Measured **over two body heights** instead, every edge in the table stays under 45° and the body tears through it and flies on. Rock's ledges need the same. **Until that is in, the edge belongs in the toy and in pictures, not in the game.**

**Slumping is not healing (ruled).** Combat's rows refill sand, snow, mud, ash and shingle by 20 to 60% over 2 to 20 seconds. That raises the floor again while the player watches, which reads as the ground healing. Instead:
- The hole takes its **settled** shape from the start. The table above already includes it, so `refill` goes to 0.
- What slides is wall material going down, inside the blow's own dust, over within **1 second**.
- Mud's floor doesn't rise. Water stands in it.

**Rims (the plan's rule, and good for play).** A fresh crater has a raised rim, taller for a harder hit: about **0.5, 0.7, 0.9 and 1.3 bh** for a full hit at tiers 1 to 4 on soil, as the game works it out today. It gives a skidding body a lip to fly off. Inside an old crater a new blow raises no rim, and the low side of a slope is never filled.

### 1.5 Layered rock: the first picture

Bare rock with no soil on it, in beds of about 0.8 bh (60 units). Radius x depth for holes, width x depth for grooves, in bh. **A proposal until Orb has seen the toy.**

The stand-in built both shapes at the same volume ([wide](../../prototype/planet-ground-toy/stills/05-two-craters-wide.png), [deep](../../prototype/planet-ground-toy/stills/06-two-craters-deep.png)). The wide one barely reads as a crater and the deep one reads at once, so hard ground takes the deep one. **Judge depth from the fight's own view,** which looks almost level along the ground: that's why wide and shallow vanishes there, even though it shows its layers from above (Camera, Art). Soil had almost the same flat shape, and Art's pictures showed the same fault there (§1.4). In the data that is one row: rock's radius factor 0.9 to **0.7**, its depth factor 0.8 to **1.3**.

| Blow | Tier 1 | Tier 2 | Tier 3 | Tier 4 | Its own mark |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Stomp** (a heavy blow into the ground) | Cracks, 1 out | 1.4 | 2 | 2.7 | A star of cracks from the feet, chips of rock. Never a hole |
| **Slam** | Cracks and tipped slabs, 2.4 out | the same, 3.4 out | **3.7 x 1.5** | 5.1 x 2.1 | A round, many-cornered hole, even on all sides |
| **Launch landing** | Cracks and tipped slabs, 3.4 out | **3.7 x 1.5** | 5.2 x 2.2 | 7.2 x 3.0 | The same |
| **Full-power hit,** straight down | **3.8 x 1.6** | 5.3 x 2.2 | 7.3 x 3.0 | 10.2 x 4.3 | The same, with a ledge on each hard bed |
| Beds you can count in its wall | 2 | 3 | 4 | 6 | |
| **Thrown body,** full power, landing shallow | §1.9 | §1.9 | §1.9 | §1.9 | A trench along its way, sizes in [Combat's table](../combat/the-throw.md#3-the-best-landing-and-skid) |
| **Beam,** full | 2.1 x 0.5 | 2.8 x 0.9 | 4.3 x 1.4 | 5 x 2 | A long, straight cut with burnt edges. No blocks thrown |
| **Signature** | 11 x 4.7 | 17 x 6 | 27 x 6 | 40 x 6 | The hole, with every bed down to its floor. It stops at 6 deep (§3.3) and grows wide from there |
| **Powering up** | 2.1 x 0.5 | 6.5 x 1.4 | 12 x 2.7 | 20 x 4.3 | A wide dish, as today, so the fighter standing in it stays on show |

**The walls are steps, not a slope.** Each hard bed is a ledge: a riser of one bed (0.8 bh at most) and a tread at least as wide as the riser is tall, so the whole wall is never steeper than 45° and a body can still skid up and out (§1.4). The ledges are broken here and there by slumps of rubble, never a clean ring right round, or it looks like a quarry (Art's finding). Below the last ledge the middle is an even dish, at least 3 bh across, so two fighters can trade blows on it.

| With a full-power hit | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | :--- | :--- | :--- | :--- |
| Rim height (worked out from the wide shape; keep it) | 0.3 | 0.4 | 0.55 | 0.8 |
| Cracks run past the edge by (first values, in radii) | 0.5 | 0.75 | 1 | 1.5, and join nearby craters |
| Largest block (first values, up to Art's 1.2) | 0.4 | 0.6 | 0.9 | 1.2 |
| New | Two beds open | Slabs tip along the edge | Slabs stand up; blocks sit on the ledges | The ledges show from high above |

**Tier 1 leaves room** because rock only cracks under a force of 5. At tier 1 a slam or an ordinary launch leaves cracks, and only a full-power hit or a signature opens a hole. Pile-On's plain slam only cracks it until tier 4. A beam burns its cut at any tier.

**The two craters in the picture:** the older is a tier-2 full hit (5.3 x 2.2), the newer a tier-4 one (10.2 x 4.3), with centres about 13 bh apart so the new one cuts the old one's edge. The coloured bed has to lie **0.8 to 2 bh down** to show in both walls.

**Other hard ground,** same idea (radius and depth factors): frozen soil 0.75 and 1.4, cooled lava 0.75 and 1.3, a street 0.85 and 1.4. Ice is narrower too but stays shallower, and shows mostly as cracks and plates. Every soft ground is now about as wide as rock and shallower, with its own kind of wall (§1.4).

**Being buried stays as rare as today.** A body is held in a crater at least 1.75 bh deep. That limit has to go up by the same factor as the depth, as already ruled for every ground, or deeper rock would bury fighters from tier 2.

### 1.6 A street is its own ground

World lays paving 0.4 bh thick on 1.2 bh of road base, over whatever was there.

| Blow | Mark |
| :--- | :--- |
| Stomp | A ring of cracked slabs. Each stays in its place |
| Slam, full hit | A steep-sided hole with slabs tipped in all round it: 4.6 x 1.6, 6.4 x 2.3, 8.9 x 3.2 and 12.4 x 4.4 by tier for a full hit. Tier 1 goes to the bottom of the road base, tiers 2 and 3 show the soil, tier 4 the first rock |
| Thrown body | A strip with the paving gone, slabs lying tilted along both sides (§1.9) |
| Beam | A straight, burnt cut. The paving beside it stays flat |

- **Markings belong to their slab.** A lane dash tips, breaks and lies with it. It never bends, stretches or zig-zags, and is never drawn across a hole.
- **Damage always wins over the road.** Nothing about the street, the camera or the flight's line redraws a road over a mark. Orb, 19 December: "the road parallel to my fighter seems to wipe them out".
- **In a fight** paving is hard ground: long skids, a full bounce. Broken paving is rubble: a body tumbles on it.

### 1.7 Slopes that let go

**When.** A full-power hit from tier 3, or any signature, that leaves a slope steeper than its ground can hold (World's `letGo`). It cuts the top and leaves pieces below. New ground is never laid. The part that goes is about 1.5 times the crater's width at tier 3 and twice at tier 4. Sand and scree may run a little at any tier, as a look only.

**What happens to a fighter on it (ruled; the same for both sides, whoever caused it):**
1. **You see it coming.** Cracks open along the top and it rumbles for half a second first (30 ticks, *first value*).
2. **A fighter in control stays where they are.** The ground drops away and they're in the air at the same height, every move still theirs. No stumble, no damage, no lost press.
3. **A fighter at the foot** is pushed along with the slide at 0.8 of its speed while they stay in it, with every move still working. Any move out of it ends the push.
4. **A body not in control** (thrown, skidding or down) rides it to where it stops and gets up no later than it would have. If the slope went first, its send just goes on over the new ground.
5. **It never breaks up an exchange, hurts, buries or scores.** Two fighters trading blows on it carry on in the air.

**One at a time** near any player, over within 2 seconds. This replaces the landslide wear and burial in [living-destruction-numbers.md](living-destruction-numbers.md) §4 for this work.

### 1.8 The same sizes, for sound

Audio's first bands ([ground-breaks.md](../audio/ground-breaks.md) §4) against this ladder. What changes:

| What happens | Plays |
| :--- | :--- |
| A light blow near the ground | Nothing of its own. The fight's sound covers it |
| A stomp or heavy blow, a blow on bare rock under force 5, a slam under force 1.3 | The ground's **hit** |
| Force 1.3 to 18: slams, launches, full-power hits at tiers 1 and 2 | **Break and after** |
| **Force 18 and over:** full-power hits from tier 3, launches at tier 4, every signature, powering up from tier 3 | **Break, after and deep** |
| A trench | The hit where the body touches, the slide for as long as it runs, one after where it stops. Break as well from force 18 |
| A blow on ground that can't get deeper (§3.2) | The same as on fresh ground, by the blow's own force |

- **Why 18 and not 4:** at 4, a tier-1 full hit already plays "deep" and nothing is left for later tiers. At 18 it means "you've reached the rock".
- **Which ground speaks:** the **hardest** layer that makes up at least **a tenth** of the depth, not the deepest one at a quarter. Even a tier-3 hit is mostly soil, and it should sound like rock. On a street the deepest layer is soft soil, and a street should still crack.

### 1.9 The trench a skidding body leaves

Orb, 19 December: "the slides need a lot of work, I have not seen a slide that I liked in game yet." This is that mark, and it comes before slopes. All first values, to be judged in the toy.

> **Sizes live in one place: [Combat's table](../combat/the-throw.md#3-the-best-landing-and-skid),** rock and soil, both ends of the trench (22 December). This section had its own list and it was out of date: World has since widened the deep ones so no side reaches 45°. Build from Combat's. **What stays here:** the look, the heap, the longest lengths and the kinds of ground.

**One look tells you the way.** A crater is the same from every side. A trench must never be. Its two ends look different, and everything between leans one way:

| Part | What it looks like |
| :--- | :--- |
| **Where the body touched** | A clean, open scoop, about one and a half times as wide as the trench and no deeper, hardly any loose stuff |
| **Along the sides** | Raised edges, by ground: slabs, sods or a bank ("What stands up beside it", below). Splits, slabs and thrown wedges lean **forward and outward, away from the start,** like spray thrown off a skid, a pair about every 4 bh. Never backward |
| **Along the floor** | Deepest just past the scoop. It narrows and gets shallower as the body slows, from Combat's touch size to its end size. **It keeps at least its end size until 3 bh before the body, then climbs evenly to level under it** ("All the way to the body", below). Straight scrape lines run with it |
| **Loose pieces** | Pushed along, so they are few at the start and get bigger and closer together toward the end |
| **Where it stopped** | A heap shoved up past the trench, taller than the raised edges, and a fan thrown past it. The body lies against the heap, not on it. **Its height is half the depth where the body touched: 0.4, 0.6, 0.8 and 1.1 bh by tier** on rock and soil, with no side at 45°. Sand, ash, shingle, rubble and snow take the same heights, or the heap would be lower than their banks |

**All the way to the body** (22 December, from a picture of real throws at tiers 2, 3 and 4). The trench faded to 0.1 or 0.2 bh and stopped 8 to 12 bh short, so the ground behind the thrown fighter was untouched at every tier. That's where the player is looking. **At least this deep and wide until 3 bh before the body:**

| End size, bh (Combat's) | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| Depth, rock and soil | 0.5 | 0.7 | 0.9 | 1.2 |
| Width on rock | 1.9 | 2.3 | 3.0 | 4.0 |
| Width on soil | 2.4 | 2.8 | 3.4 | 4.1 |

- **The last 3 bh are an even slope up to level.** At tier 4 that's 22°. It takes the place of the thin furrow this page had there.
- Other grounds take their usual share of these. Ice stays at 0.3 at most.
- **The throw doesn't change:** same length, same hops, same stop. The trench is cut behind the body.
- **For the 26 December copy only,** if these depths change the throw or can't be ready: at least 0.35, 0.55 and 0.8 at tiers 2, 3 and 4.

**The two ends carry the message, and the side marks only back them up.** Marks that lean forward make a row of V shapes whose points face **back** the way the body came, so a quick eye could read them as arrows pointing the wrong way. If the test below fails, drop the side marks before touching the ends.

**The trench starts with the scoop (settled),** because the body lands hardest there and Combat's landing rule digs there. A very flat landing gives a flat scrape that deepens over its first half, as Art drew it.

**The test:** cover either half of the trench and you can still say which way the body went, close up and from high above.

**What grows by tier** (full power, landing shallow, on soil):

| | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | :--- | :--- | :--- | :--- |
| Width, depth, usual length | Combat's | Combat's | Combat's | Combat's |
| **Longest,** bh (landing almost flat, nothing in the way) | 18 | 28 | 44 | 67 |
| New | The surface torn open | Raised edges stand clear | Big slabs or clods along the sides | The layer under it shows along the floor |

**No deeper than Combat's list,** though Art's picture is half again deeper. At tier 3 the trench ends 0.9 deep, just under a fighter's height. Art's ends 1.1 deep, over their head, and it would have to start half again as wide.

**Bowl or trench: a landing makes both, by its angle (Combat's rule, yes, to try).** The part of the force going into the ground digs the scoop, and the part going along it cuts the trench. A steep landing is nearly all bowl, a flat one nearly all trench. Today it switches at 70°, so 69° leaves a scrape and 71° a full bowl.

**Feet pushed back along the ground** (a knock-back the fighter stays standing in) leave two lines, never a trench. In the game they cut 1.0 to 1.6 bh deep from tier 2, as deep as the fighter is tall. First values:

| | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | :--- | :--- | :--- | :--- |
| Depth on soil | A scuff | 0.05 | 0.1 | 0.2, shin deep |
| Length (Combat's) | 3.5 | 5 | 6.5 | 8 |
| New | Two scrapes and dust | Turf torn in two strips | A small push of earth behind the heels | A bigger one, and loose clods |

Rock, ice and streets take scratches and no depth; from tier 3 a street's paving cracks along both lines. Sand, snow and mud take twice the depth.

**A flat smash across the ground: does it break Orb's rule?** On its own, yes. It lands at a force of 1.2 to 4.9, so its mark on open ground is 1.7 times as wide at tier 4 as at tier 1, where a full hit downward grows 2.7 times. Orb asked for fighters to "unleash more environment destruction as they power up through transformations".

**What it hits should carry the growth, not a longer mark.** A smash loses almost half its speed every second, and a stronger one keeps enough to break things much further away. How far off, in bh, a full-power smash still breaks (*arithmetic,* level flight):

| | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| A house | 30 | 51 | 79 | 118 |
| A low tower, or bare rock | 6 | 26 | 54 | 93 |
| A tall tower | Not at all | Not at all | 21 | 60 |

- **So a wall, a town or a cliff 40 to 100 bh away** is out of reach at tier 1 and breaks at tier 4. [Planets worth fighting on](planets-worth-fighting-on.md) puts one there on each side of the start.
- **What the body meets breaks by the force it still has there,** as any landing does. A hill or a cliff is cut down from its top, since the ground can't be dug sideways.
- **Not a longer trench:** the body comes down steeply with little speed left (72° at tier 4), so a long mark there would be a lie.
- **On an open plain** the landing stays small. The growth is the distance, and the dust and bent trees under the low part of the flight that VFX already plans ([flight-lines.md](../vfx/flight-lines.md)).

**A fault to fix with it.** In the game a full-power trench is already at its depth limit of **2 bh by tier 2** (`D_MAX`), so tiers 3 and 4 dig no deeper. Only its width still grows. The depths above leave tier 1 room and lift the limit at tier 4.

**On each ground:**

| Ground | Tier 1 | Tier 2 | Tier 3 | Tier 4 | Size and length against soil |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Rock** | A row of chips and scratches with short broken stretches | A continuous split groove, slabs tipped outward | Stepped sides, blocks shoved up along both edges | Two or three beds showing, long cracks ahead of the stop | As deep. Narrower at tiers 1 and 2, as wide from tier 3. Longest 22, 34, 51, 77 |
| **Soil** | Turf rolled back from a shallow furrow | Clods thrown in wedges, bare earth between | Banks a body can lie against, small trees pushed over forward | Down to the first rock in the scoop at the start | As above |
| **Sand** | A smooth dent | A soft groove with slumped sides | Wide, with long pointed wedges of thrown sand | A broad valley and one big bank at the end | Wider (1.3), half as deep. No cracks, no blocks. As long as soil |
| **Ice** | White scratches | Scratches and a line of cracks | A shallow gouge, plates tipped forward at the end | The sheet splits along the line. Thin ice opens to water | Hardly any depth (0.3 at most). The longest: 31, 44, 64, 91 |
| **Street** | Paving torn up in a strip, the road base bare | Slabs tilted along both sides, like dropped cards | The road base dug out, kerbs broken outward | Through to the soil, slabs stacked at the end | Narrower (0.85) and 0.7 as deep. As long as rock |

- **For every other ground,** World's `trench.json` holds the shares of soil's width and depth (parked with its trench patch). The two or three given here are the same ones.
- **A street's markings show the way too:** the dashes ride on their tilted slabs, pushed forward out of line.
- **Ice has no heap to show the stop,** so the cracks do it: one line behind the body, and a burst of them fanning ahead of where it stopped.

**What stands up beside it, by ground** (22 December, after the same five slabs were seen in sand as in rock). **The material decides, and only ground that breaks in plates raises slabs.** First values:

| Ground | Along the far side |
| :--- | :--- |
| **Rock, paving, frozen soil, cooled lava** | **Slabs, from tier 2.** At tier 1 only chips, or paving lying flat. Each kind of rock keeps its own shape ([VFX's table](../vfx/ground-breaks.md)), and the old lava field its low ridge of clinker. No bank |
| **Ice** | **Nothing stands at tiers 1 and 2:** scratches and cracks. From tier 3, thin plates tipped forward, leaning 30° at most, no point over 0.6 bh. The gouge is only 0.3 deep, so tall blocks couldn't have come out of it. On sea ice the floes tip, then settle flat in the water. No bank |
| **Grass and forest floor** | A bank of earth with thin, bent **sods** lying on it, soil side showing. They reach at most 0.2, 0.3, 0.4 and 0.5 bh over the bank by tier, droop at the ends and never stand. Bare soil has clods instead, under the same limit |
| **Sand, ash, shingle, rubble, snow, mud** | **No slabs at any tier.** A furrow, a low bank along both sides and the heap. Thrown wedges lie on the bank and are no taller than it |

| The bank, bh | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| **Height just past the scoop** | 0.25 | 0.35 | 0.5 | 0.7 |
| Height where the trench ends | 0.15 | 0.2 | 0.3 | 0.4 |

- **It's about a third of soil's trench depth,** the same on every ground that has one. Mud holds only half of it, bank and heap both. It dies out along the last 3 bh, so the heap is always the tallest thing at the stop.
- **It's a slope, never a step:** 30° at most on both sides, so the 0.8 step rule and the 45° limit both hold. Its top wavers by about a quarter and slumps here and there, or it looks like a kerb.
- **On the near side it lies almost flat** and shows by its colour, as everything there does.
- **Thin cover over hard ground:** where the trench cuts 0.4 bh or more into rock below, slabs of that rock stand there, by rock's line above. In ordinary soil, 2 bh deep, no trench cuts that far: the tier 4 scoop only shows rock in its floor.

**Wherever slabs stand, no two alike:**
- Each differs in height from the one before by at least a quarter. The whole row still shrinks as the body slows.
- **One in three lies nearly flat** (under 10°), picked by chance and not every third. Never more than three standing in a row.
- Each gap is 0.6 to 1.4 of the usual one. **That goes into the step list picture and sound share,** so each thud still meets its slab, and every player sees the same row.
- A street's slabs are cut to one size, so they differ by tilt and by how far they've slid.

**The test:** take the colour away and look at the outline alone. Nobody should take sand for rock, or grass for either.

**What it does:**
- **It opens as the body passes,** never ahead of it and never afterwards. The heap arrives when the body stops, with the last thud.
- **It ends where the body ends.** Off an edge, it leaves a notch in the edge. Against a wall or a ledge, it leaves a cracked face and pieces at the foot.
- **It changes at a border.** From grass onto a street it's a furrow, then torn paving, in one unbroken line.
- **It fills with water** from whichever end touches water.
- **Nothing stands up on the camera's side.** Slabs, clods and raised edges on the near side lie almost flat, or they'd hide a fighter behind them (Camera's finding). The far side carries the tall pieces, and the near side shows the way by its splits and scrapes.
- **It never hides or traps anyone.** A trench isn't cover, as already ruled, and any move takes you out of it.
- **It stays,** whatever the camera, the flight's line or a road does.

**What the record needs.** The game keeps a trench as separate short pieces with no speed, and nothing says where the body stopped. One record for the whole trench would do it: its two ends, the force at each, its width, and the **kind of touch** (feet, body, beam, shot, blast). No number for tier is needed: force has it.

## 2. What the ground gives back

Physics only, the same for every fighter. No meter, no bonus, no win from it (ADR 0014).

| What | The rule | State |
| :--- | :--- | :--- |
| **Footing** | A fighter standing on broken ground stands on its real shape, feet on the slope. It never slows a move, delays a press or trips anyone. The one exception already ruled stays: 6 ticks before moving, at the end of a skid in mud | Rule |
| **Skid** | Hard ground skids far, soft ground stops a body soon (rock 0.8 of the braking, soil and sand 1.3). On ice, control comes back where rock would have stopped the body, and the rest is a glide | Rock, soil, sand in the game; ice ruled |
| **Bounce** | A send still gets at most one bounce off the ground. How high depends on the ground: rock, paving and ice **1**, soil 0.8, sand and ash 0.5, snow 0.4, mud 0.2. These are heights; the data holds speeds, so it takes their square roots (Combat's table). **To try:** a body bounces only where the ground **didn't open**, at any tier. Today tiers 1 and 2 never bounce, by Orb's "crater or a trench" rule, so Orb's eye decides | First values |
| **Lips and walls** | A body skidding up a crater's side flies off the lip. A wall too steep to climb stops it | In the game |
| **Cover** | A bowl at least 1.5 bh deep, or a heap, is in the way of a flat beam or shot, which digs into it first. It hides nobody: the target lock and the picture never lose a fighter in a hole. It covers a fighter only from someone firing flat from a few steps back (§3.3). **A beam ends where the ground stops it:** nothing behind the wall is cut or damaged. Today its cut runs on and can hit buildings there | The 1.5 is ruled; Combat has confirmed it in the code |
| **Loose pieces** | They fly, land and lie there. A passing body kicks them. They never hurt, trip or block | First cut |
| **Water** | A hole that reaches the sea, a lake, a river or wet ground fills from that side, over seconds. A full hole is water like any other: wade under 1 bh, skim when fast. It never traps, slows or hurts | World's design (`low-impact-water.md`), off |
| **Slopes that let go** | A fighter in control ends up in the air where they stood. The full ruling is §1.7 | First cut, for the toy |

**A trench across a river** (the plan's first water test): the river turns into the trench, the far bed runs shallow, and both stay that way. The fight only gets a new wet place.

**What it must never do:**
- Pick a side. No fighter reads the ground better, and no computer fighter goes looking for good or bad ground.
- Offer the best move. If one kind of ground makes one blow clearly best, the ground's number changes, not the blow's.
- Take a press the player would otherwise have had.

## 3. How much is too much

### 3.1 When a wrecked place reads worse

Not when it is all broken. A picture full of cracks and old craters is the reward. It reads worse when the **shape** gets in the way:
- **feet are lost** in steps and pits, so standing and hovering look alike;
- **the fight sinks** into a pit and the skyline goes;
- **the next big hit shows nothing new.**

**The measure, on soft ground:** in the 15 bh round the fighters, the share of the ground that steps up or down **more than half a body within two body heights**. Beside it, the deepest point below the untouched ground.

I ran a [rough model](runs/ground-that-breaks/probe.mjs): landings scattered along one line of ground, 200 runs each, with World's cut-only craters, the game's rims and every landing a full-power one. It overstates things, because a real fight's line turns and drifts and most sends are smaller. It is good for comparing rules, not for predicting a match.

| Case | Rough share, as proposed today | Deepest | Rough share, with the two rules below | Deepest |
| :--- | ---: | ---: | ---: | ---: |
| A duel at tier 1, 30 landings | 63% | 3.6 bh | **46%** | 1.6 bh |
| A duel at tier 4, 30 landings | 73% | 10.4 bh | **53%** | 4.7 bh |
| A duel climbing from tier 1 to 4, 35 landings | 75% | 8.8 bh | **61%** | 4.6 bh |
| Pile-On, 300 slams at today's size | 73% | 15 bh | **12%** | 2.4 bh |
| Pile-On, 300 slams at the new size, tier 1 | 38% | 2.4 bh | **5%** | 0.8 bh |
| Pile-On, 300 slams at the new size, tier 4 | 74% | 13 bh | **21%** | 2.6 bh |

**Soil's narrower holes cost something here.** With the old wide bowl the three duels read 29, 36 and 48% with the rules, and Pile-On at tier 4 read 13%. The holes are less deep overall, but steeper. The model draws smooth walls, so the torn edge adds a little more.

**The climbing duel improves least, on purpose:** each new tier digs in full, because that is the growth Orb asked for. If it reads badly, that is the first case to look at.

Craters a match are about 35 in a duel today. Pile-On can reach a slam a second.

### 3.2 The rules

**Rules 1 and 2 are to try, not settled** (Executive Producer, 21 December): they bend Orb's words quoted below. The joined toy gets a button for them and Orb's eye decides. The same goes for the smaller tier 1 (§1.2).

1. **Broken ground gives less.** A blow landing on ground already broken digs less deep, by how much of its footprint is old: all old ground gives **a quarter** of the depth (`brokenGives` 0.25).
   - A blow **bigger** than what broke it (radius at least 1.25 times) digs in full. So a fighter who has powered up always cuts deeper than the fight so far.
   - Orb's escalating repeats stay for the ones a player **means**: a body hit again while it still lies in the crater it made deepens and widens it, up to twice. Two landings that only happen to fall near each other are not a repeat. **This is narrower than the rule in the code** (`repeatCraters`, off today), which counts any landing near the middle of any old crater. In the model that version raises the rough share by about two fifths (46% to 65% in the tier-1 duel). Orb's words were that "each time you launch an opponent against something, the more destroyed it will be". That still holds: every landing digs a little more, breaks more and shows more, until the place reaches its floor.
2. **A place has a floor.** No spot goes deeper below the untouched ground than **twice the depth of the biggest single blow to land there** (`placeFloor` 2), and never past §3.3's limits. A bigger blow brings its own, lower floor.
3. **A blow that digs nothing still answers.** Full dust, thrown pieces, a shake and fresh cracks over the old ones, sized by the blow. Never a hit that seems to do nothing.
4. **Nothing heals in front of the player.** No refilling, no smoothing, no mark removed inside any player's picture. If the record is full, the game merges small, old marks far from everyone, and only where the shape barely changes.

Rules 1 and 2 are settled at the moment of the blow and stored as the crater's own depth, so there is nothing new to keep in step online.

**If it still reads badly in the real game,** in this order: lower `brokenGives`; lower the slam's share; then let Pile-On's next arrivals land on the less broken side, inside the distance they already use. Its rests can already turn the course toward ground nobody has fought over (the `rest_swing` trial row). Never by moving a player or by mending the ground.

### 3.3 How deep a hole may get

**An ordinary hit: 4.5 bh. Anything at all, a signature or a place after many hits: 6 bh.** Past its limit a blow goes wider, not deeper. The biggest ordinary hole, a tier-4 full hit on a street or on frozen soil, just fits the first.

| The fight needs | Why these depths keep it |
| :--- | :--- |
| **To see the fighter at the bottom** | Camera worked it out ([broken-ground.md](../camera/broken-ground.md)): one picture holds both fighters until they're 7.9 bh apart in height at tier 1 and 5.3 at tier 4, so an ordinary hole fits today. With Camera's small change (10.5 and 7.9), 6 bh fits at any tier. That's why nothing goes past 6 |
| **To hit them** | A lunge reaches 18 bh, so it covers the deepest hole from its edge. From the air, any shot or beam that looks down at **20 degrees or more** reaches the bottom of any single blow's hole; after many hits in one place it takes 28. From the ground, flat fire hits the wall unless the shooter is within a step or two of the edge |
| **To get out in one move** | Any dash, jump or launch upward leaves it. Pushing sideways climbs the steps without stopping, because no step is higher than 0.8 bh |
| **Room to fight at the bottom** | At least 3 bh of open floor |
| **Hits to go somewhere** | From the middle, a send has to rise about 23 degrees to clear the edge. A flatter one hits the wall: a good crunch once, dull if it's every time |

**So a deep hole is cover from flat fire, for both sides alike.** I'd keep that: the answer is to go up or go in, and both are one press. It only turns bad if a computer fighter keeps firing at the wall, so it has to rise or close in instead.

**The last row is the one I'd watch.** If flat hits keep dying against the walls, the first thing to try is that a send at a force of 5 or more breaks through the top ledge and flies on. It isn't in the rule now.

**The rough share isn't a fair test on hard ground.** Steps are its shape, so the number is high by design. In the model with §3.2's rules, a tier-4 duel on narrow, deep rock reads 59% where the wide shape read 36%. For hard ground QA judges the table above instead.

**Cut-only craters on a slope: yes.** World asked whether the floor may tilt with the hill. It may. A flat floor needs ground built up on the low side, which the plan rules out.

## 4. What stays between fights

| | During | Afterwards |
| :--- | :--- | :--- |
| **Versus** | Everything stays, for the whole match | **A rematch keeps the damage** and starts at its edge. New match starts whole, somewhere else ([the-rematch.md](the-rematch.md), 22 December, which replaces the fresh spot an eighth of the way round and the setup switch) |
| **Pile-On** | Everything stays, through every wave. Between waves fires go out, dust clears and water settles. The shape doesn't change | As versus |
| **Campaign** | Everything stays, through an episode, an arc and every return to that planet | A new story starts everything anew |

- **The campaign is Orb's own answer:** a city you flatten "stays flattened the next time that planet comes up", and "starting a new story should begin everything anew".
- **The versus rule is my reading** of the same answer. Orb's note spoke of the story, so versus needs their yes.
- **Between episodes the look may age and the shape may not.** Grass creeps in, lava goes dark, a crater by water becomes a lake. A hole stays a hole.
- **Rebuilt towns:** [campaign.md](campaign.md) lets a town be rebuilt between episodes. That now happens **only when the story says so**, with the scars still in the ground round it. It is never a quiet reset.

## 5. The planet's settings: play or scenery

No setting changes a number in §1 or §2, and none favours a fighter. A setting matters only by deciding **which ground and what features you meet.**

| Setting | In a fight |
| :--- | :--- |
| **Changes how it plays** | |
| Planet size | Yes: how soon a send comes round again, and how much fresh ground there is |
| Land and sea | Yes: how much of the fight is over water, where nothing scars |
| Temperature, Polar ice, Ice caps | Yes: ice glides, snow swallows, warm wet ground is mud |
| Rain | Yes: sand against soil against mud, and whether holes fill |
| Mountains or plains; How tall and rugged | Yes: faces to be thrown into, slopes that let go |
| Forest | A little: trees slow a low send |
| Volcanoes and island chains | A little: ash and cooled lava underfoot |
| Rivers; Lakes | A little: holes that fill, water to skim |
| Number of cities, Megacities, Towns | Yes: towers to be sent through, paving underfoot |
| How worn the world is | Yes: it starts partly broken (limit below) |
| **Scenery, or where things are** | |
| Number of continents, Continent shape, Where mountains rise, Climate pattern | Which places lie next to each other. Seen from high up |
| Where places are built, City sprawl | Which ground a town stands on |
| City variety, Roads, Landmarks, One great landmark | Looks. A road is a strip of paving |

**Three promises, whatever the settings:**
1. **A fair start.** Both sides open on the same kind of ground, at about the same height (within 2 bh).
2. **Something to break.** The opening is within one launch of dry land, even on a planet that is mostly sea.
3. **Old battlefields start readable.** Craters made before the match keep the rough share at **10% or less** at the opening, and count as broken ground from the first blow.

**Test 10 (an ice age and a warm planet break differently)** is then met by the ground kinds alone, with no special rule.

## 6. QA's rows

| # | Row | Pass |
| ---: | :--- | :--- |
| 1 | Crater size by blow and tier, on soil | Within 10% of §1.1 |
| 2 | Same blow, each tier up | Always larger, on every ground. A Pile-On slam at tier 4 at least 2.5 times as wide as at tier 1 |
| 3 | Light and heavy blows | 0 craters |
| 4 | Every kind of ground, one full hit at each tier | Within 10% of §1.4, and told apart in a still picture without a label |
| 5 | Layers, where the soil has its usual depth | A tier-1 full hit shows soil under the skin. No ordinary blow shows rock before tier 3. A tier-4 full hit shows two beds |
| 6 | Ground raised by a blow, any slope | 0 points inside the crater, inside an older crater, or on a slope's low side. Only a fresh crater's rim rises |
| 7 | Floor of a finished crater, watched for 30 s | Doesn't rise after the first second. Water may |
| 8 | Rough share near the fighters, on soft ground | A duel at most about **three fifths** at the end; Pile-On at most about **a fifth** at any wave's end. First limits, from the model's worst case; Orb's eye on the toy sets the real ones |
| 9 | Deepest point | Never past twice the biggest blow there, a meant repeat counting as the blow it grew to |
| 10 | A blow that digs nothing | Always has dust, pieces and fresh cracks |
| 11 | A mark inside any player's picture | Never removed or changed, except by a blow, water or a slope letting go |
| 12 | Mirror match, 300 fights on each kind of ground | Each side wins 45 to 55% |
| 13 | Same pairing across kinds of ground | No kind moves the win rate more than 5 points from soil |
| 14 | Presses lost or delayed by the ground | 0, except mud's 6 ticks |
| 15 | A rematch and a return in the campaign | The same scars in the same places. A new story: none |
| 16 | 200 rolled planets | The three promises in §5 hold on all |
| 17 | Layered rock, §1.5's four blows at four tiers | Sizes within 10%. Below a force of 5, cracks and no hole. A viewer names the blow from a still of its mark |
| 18 | Two craters in one rock | The coloured bed at the same height in both walls, within a tenth of a body |
| 19 | A street hit, then the camera turned and the fight's line swung | No marking bent or drawn over a hole; no mark gone |
| 20 | A slope let go under each side, mirrored, 100 times | Same height, moves and health for both. 0 presses lost, 0 damage, 0 exchanges broken |
| 21 | Deepest ordinary hole from one hit; deepest hole of any kind | 4.5 and 6 bh at most |
| 22 | A fighter at the bottom of the deepest ordinary hole, the other on its edge | Both whole in one picture. The same at 6 bh, with Camera's change on |
| 23 | Getting out of any hole | One press, or holding the stick sideways without a stop |
| 24 | Sends made from inside a hole that end inside it | Under 30 in 100 |
| 25 | Bodies buried a minute, on each hard ground | The same as today |
| 26 | A trench on each ground at each tier, half of it covered, shown for a second | At least 9 of 10 answers name the way the body went |
| 27 | Trench depth, tier by tier at full power | Always deeper than the tier before |
| 27b | A full throw at each tier, rock and soil: depth measured 3 bh before the body, not where the trench ends | At least the end size in §1.9. A still a second after the stop, the thrown one's half alone: tiers 2, 3 and 4 told apart |
| 28 | A trench after a camera turn, a course turn and a trip round the planet | The same mark |
| 29 | A landing at 69° and one at 71°, same force | Marks within a tenth of each other |
| 30 | A computer fighter whose rival is down a hole | Never more than two flat shots in a row into the same wall |
| 31 | A beam stopped by the ground | 0 damage behind where it stopped |
| 32 | Knock-back on the feet, any ground and tier | Never deeper than 0.4 bh, and always two lines |
| 33 | A full-power smash at a low tower 40 bh away, at each tier | Stands at tiers 1 and 2, breaks at 3 and 4 |
| 34 | A full hit on soil at each tier, a still from the fight's own camera, shown for a second | At least 9 of 10 say "a hole", and tell it from rock |
| 35 | Bodies skidding up a crater's side, soil and rock, before and after the edge | As many fly off the lip as today, within a tenth |
| 36 | The edge test: a full hit on every ground at every tier, fighter in the middle, rival 3 bh away, no split. Then the inside test: the same holes, rival 1 bh away | The edge on the rival's side in the picture, everywhere except where §1.4 lets it fail. Then: rising ground (on mud, the water's edge) in the picture on both sides, and the hole told from flat ground in a still without a label |
| 37 | Sand's walls one second after the hit | At 30° or less, and still from then on until something hits them |
| 38 | Same seed, settings and presses on two PCs, and through rollback | The same ground |

## 7. What I need, and what I left out

- **World:** soil's torn edge (§1.4); radius 0.65 for soil, turf, forest floor, snow, sand, ash, shingle, rubble, ice and mud, with depth 1 for soil, 1.12 for snow, 0.9 for the loose ones, 0.8 for ice and 0.48 for mud, all as settled, so `refill` stays 0; rock, paving, frozen soil and lava at §1.5's factors, with stepped walls; the trench's depths by tier (§1.9); the depth limits (§3.3); the soil depth and beds in §1.3; rims only on fresh ground; `brokenGives`, `placeFloor`, the radius share by tier and `refill` 0 as data, each off; the tilted floor may go ahead.
- **Simulation:** one record for a whole trench, and the kind of touch on every record (§1.9); does a fighter pushing sideways step up 0.8 bh without stopping, and can a skid read its slope over two body heights (§1.4)? Both after Orb's next copy.
- **Encounter and World:** no bowl from a beam, the beam's cut by tier, and nothing past where it stops (§1.1, §2); scuffs, not a trench, from pushed-back feet; the slanted landing's split (§1.9).
- **Encounter:** a computer fighter goes up or in when its rival is down a hole (§3.3).
- **The joined toy and Research's lab:** §1.4's soil, §1.5 and §1.9 first; then §1.2's two sizes of tier 1 side by side, and §3's rules on and off after 30 hits, with a climb through the tiers.
- **Orb, one question, when there is a toy to press:** should a versus rematch keep the last fight's scars? My answer is yes.
- **Left out:** ground that hurts by itself, beyond the hazards already ruled; hiding in holes (held for the stealth fighter); any score for damage; the meteor, which keeps its own numbers.
