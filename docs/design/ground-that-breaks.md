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

Combat is writing `docs/combat/blows-on-ground.md` on this scale, with angle and contact shape. Where a share there differs from §1.1, Combat's share wins and the sizes follow from it.

## 1. The ladder

### 1.1 On plain soil, by blow and tier

Craters are **radius x depth, in bh**, for a straight-down landing at launch speed. A shallow landing makes a trench instead.

| What lands | Tier 1 | Tier 2 | Tier 3 | Tier 4 | From |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Light blow,** thrown within 1 bh of the ground | Scuff, 0.5 wide | 0.7 | 1 | 1.4 | First value. Paint and dust, never a hole |
| **Heavy blow,** same | Cracks underfoot, 1 | 1.4 | 2 | 2.7 | First value. Paint and a few loose pieces, never a hole |
| **Slam** (a grab's throw or slam) | 2.7 x 0.6 | 3.8 x 0.8 | 5.2 x 1.2 | 7.3 x 1.6 | Worked out, a quarter share |
| **Launch landing** (a lit launcher, a clean heavy's send) | 3.8 x 0.8 | 5.3 x 1.2 | 7.4 x 1.6 | 10.4 x 2.3 | Worked out, half share |
| **Full-power hit** (a full B, a charge at level 3, a break) | 5.4 x 1.2 | 7.5 x 1.7 | 10.5 x 2.3 | 14.6 x 3.2 | Worked out, full share |
| **Trench** of a full send that lands shallow: width x depth | 3.1 x 1.2 | 3.7 x 1.6 | 4.6 x 2.0 | 5.9 x 2.0 | Worked out from World's slide, before its furrow factors |
| **Beam,** full: groove width x depth | 9 x 0.45 | 13 x 0.6 | 18 x 0.9 | 25 x 1.2 | Worked out. Wide and shallow |
| **Beam,** quick: the same | 4.5 x 0.2 | 6.3 x 0.3 | 8.8 x 0.4 | 12 x 0.6 | Worked out |
| **Signature or finisher** | 16 x 3.5 | 23 x 5 | 31 x 7 | 44 x 10 | Worked out, nine times the energy |
| **Powering up on the ground** | 2.1 x 0.5 | 6.5 x 1.4 | 12 x 2.7 | 20 x 4.3 | In the game today |

- **The marks differ in kind** (the plan's rule). A stomp cracks outward from the feet. A slam makes a round bowl. A thrown body makes a trench. A beam makes a long, shallow, burnt cut. §1.5 shows all four on rock, §1.6 on a street.
- **Light and heavy blows never dig.** They are most of a fight's blows, and Orb asked for craters tuned "way down for most impacts", with the largest saved for special attacks and big, telegraphed sends.

### 1.2 Does tier 1 leave room to grow?

Orb: fighters should "unleash more environment destruction as they power up through transformations".

By size, only partly. A tier-4 crater is 2.7 times as wide as a tier-1 one, but the tier-1 full hit is already 11 bh across, most of a close picture. Two answers:

1. **Growth in kind (ruled).** Each tier unlocks a new thing the ground does (§1.3). This carries the escalation even where sizes look alike.
2. **A smaller tier 1 (to try).** The crater's radius takes a share by tier: **0.7, 0.8, 0.9, 1**. A full hit then goes 3.8, 6.0, 9.4, 14.6 bh: nearly four times from first tier to last. Only the hole changes; speed, distance and damage don't. Show Orb both, side by side, in the joined toy. **I recommend it.**

**A fault to fix with it.** Pile-On's slam always drives a body down at 2,000 whatever the tier, and the energy model no longer adds the tier afterwards. So its crater is **4.7 x 1.0 bh at tier 1 and at tier 4** (`sim/core/juggle.gd`, `_slam`). The brawl's spike has the same shape (`sim/director/brawl.gd`, at 1,800). **Ruling:** both take their crater from the energy model like every other blow. A plain slam takes a one-eighth share (**1.9, 2.7, 3.7, 5.2 bh**), a level-2 charge a half, a level-3 charge the full hit. The slam's speed stays. This also makes Pile-On's ground last (§3).

### 1.3 What each tier reaches

World's column, from the top: a skin (turf, crust), a loose layer (soil, sand), then rock in beds.

| Tier | A full hit goes down | It reaches | New at this tier |
| ---: | ---: | :--- | :--- |
| 1 | 1.2 bh | Through the skin, into the soil | The surface breaks: turf peels, paving tilts, sand sprays |
| 2 | 1.7 bh | Deep in the soil | Cracks run out past the hole. Trees near the edge fall |
| 3 | 2.3 bh | **The first rock** | Slabs stand up. A steep slope can let go |
| 4 | 3.2 bh | **About 1 bh into the rock** | A second bed shows. Long cracks join nearby craters. A ridge is notched, a cliff comes down |
| Signature | 3.5 to 10 bh | Rock at any tier | The place's own version of the signature |

**The ask of World's data:** on ordinary ground, skin and loose layer together about **2 bh deep (150 units)**, and beds in the rock about **60 units** thick, which is also Art's band. The table then comes true by itself, with no rule about tiers. Thin soil on a ridge shows rock at tier 1 and deep desert sand hides it from all but a signature. Both are right.

### 1.4 By kind of ground

These are today's look classes; World's 24 materials each point at one. Combat's factors ([biomes.md](../combat/biomes.md) §4.3, `data/biomes/craters.json`, off today), shown as the full-power hit after the ground has settled. Other blows scale the same way.

| Ground | Tier 1 | Tier 4 | What the player sees |
| :--- | :--- | :--- | :--- |
| Soil, turf, forest floor | 5.4 x 1.2 | 14.6 x 3.2 | Clods and torn turf; trees near the rim lean out |
| Paving (a street, §1.6) | 5.4 x 1.2 | 14.6 x 3.2 | Tilted slabs. Lane lines break with their slab |
| Rock | 4.8 x 0.9 | 13.2 x 2.6 | A star of cracks, blocks, clear layers in the wall |
| Sand | 7.0 x 0.6 | 19 x 1.6 | Wide, soft and shallow; the walls slump at once |
| Snow | 4.8 x 1.3 | 13.2 x 3.6 | Narrow, deep and clean-edged; powder |
| Ice | 5.4 x 0.7 | 14.6 x 1.9 | Shallow, with long cracks and plates. Sea ice breaks through to water |
| Frozen soil | 5.4 x 0.9 | 14.6 x 2.6 | Big flat plates |
| Mud | 4.3 x 0.6 | 11.7 x 1.5 | Closes in on itself and stands in water |
| Ash | 6.4 x 0.8 | 17.6 x 2.1 | A soft dish and a cloud |
| Cooled lava | 4.8 x 1.1 | 13.2 x 2.9 | Crust plates, glowing seams for 8 s |
| Shingle | 5.9 x 0.7 | 16.1 x 1.8 | Rolls back in; fills near the sea |
| Rubble | 5.4 x 1.2 | 14.6 x 3.2 | Scatters; the ground under it shows |

**Slumping is not healing (ruled).** Combat's rows refill sand, snow, mud, ash and shingle by 20 to 60% over 2 to 20 seconds. That raises the floor again while the player watches, which reads as the ground healing. Instead:
- The hole takes its **settled** shape from the start. The table above already includes it, so `refill` goes to 0.
- What slides is wall material going down, inside the blow's own dust, over within **1 second**.
- Mud's floor doesn't rise. Water stands in it.

**Rims (the plan's rule, and good for play).** A fresh crater has a raised rim, taller for a harder hit: about **0.5, 0.7, 0.9 and 1.3 bh** for a full hit at tiers 1 to 4 on soil, as the game works it out today. It gives a skidding body a lip to fly off. Inside an old crater a new blow raises no rim, and the low side of a slope is never filled.

### 1.5 Layered rock: the first picture

Bare rock with no soil on it, in beds of about 0.8 bh (60 units). Radius x depth for holes, width x depth for grooves, in bh.

| Blow | Tier 1 | Tier 2 | Tier 3 | Tier 4 | Its own mark |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Stomp** (a heavy blow into the ground) | Cracks, 1 out | 1.4 | 2 | 2.7 | A star of cracks from the feet, chips of rock. Never a hole |
| **Slam** | Cracks and tipped slabs, 2.4 out | the same, 3.4 out | **4.7 x 0.9** | 6.6 x 1.3 | A round, many-cornered bowl, even on all sides |
| **Full-power hit,** straight down | **4.8 x 0.9** | 6.8 x 1.3 | 9.4 x 1.8 | 13.2 x 2.6 | The same bowl with a ledge on each hard bed |
| Beds you can count in its wall | 2 | 2 | 3 | 4 | |
| **Thrown body,** full power, landing shallow | 3.1 x 1.0 | 3.7 x 1.3 | 4.6 x 1.6 | 5.9 x 1.6 | A trench along its way, blocks shoved to both sides, a small bowl where it stops. At most about 20, 33, 54 and 85 long |
| **Beam,** full | 9 x 0.45 | 13 x 0.6 | 18 x 0.9 | 25 x 1.2 | A long, wide, shallow cut with straight, burnt edges. No blocks thrown |
| **Signature** | 14 x 2.8 | 20 x 4 | 28 x 5.5 | 40 x 7.7 | The bowl, with every bed down to its floor |

| With a full-power hit | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | :--- | :--- | :--- | :--- |
| Rim height (worked out) | 0.3 | 0.4 | 0.55 | 0.8 |
| Cracks run past the edge by (first values, in radii) | 0.5 | 0.75 | 1 | 1.5, and join nearby craters |
| Largest block (first values, up to Art's 1.2) | 0.4 | 0.6 | 0.9 | 1.2 |
| New | One bed breaks | Slabs tip along the edge | Slabs stand up; blocks sit on the ledges | The ledges show from high above |

**Tier 1 leaves room** because rock only cracks under a force of 5. At tier 1 a slam or an ordinary launch leaves cracks, and only a full-power hit or a signature opens a hole. A beam burns its shallow cut at any tier.

**The two craters in the picture:** the older is a tier-2 full hit (6.8 x 1.3), the newer a tier-4 one (13.2 x 2.6), with centres about 17 bh apart so the new one cuts the old one's edge. The coloured bed has to lie **0.8 to 1.3 bh down** to show in both walls.

**The thing to judge first.** Art's sheet draws a narrow, deep hole. The game's sizes make a wide, shallow one, and four beds spread over 13 bh may look flat. Show both: the size above, and the same amount of rock taken out **narrower and deeper: 10.2 x 4.2 at tier 4, 3.8 x 1.5 at tier 1.** I expect the narrower one to win on rock. A 4 bh pit hides a fighter from the side, so check that the feet can still be seen from the fight's camera.

**The trench comes first.** Orb, 19 December: "the slides need a lot of work, I have not seen a slide that I liked in game yet." They meant this mark. What it should show, on every ground:
- **You can read the hit from it.** It's deepest just after the touch, where the body was fastest, and shallows out to where it stopped. A harder hit makes it longer first, then wider.
- **Raised edges, a heap of loose stuff pushed up at the far end, and a fan of it thrown past the stop.**
- **It stays,** whatever the camera or a road does.

| Ground | The trench |
| :--- | :--- |
| Soil, turf | Turf rolled up along both sides, bare earth between |
| Rock | Splits and blocks along the edges, ledges in its sides |
| Sand, ash | A smooth groove with slumped sides. Tier 1 leaves a dent more than a trench |
| Snow | A clean, deep channel |
| Ice | No trench: long white scratches and a line of cracks. The body glides on |
| Mud | A groove that half closes and holds water |
| Street | A strip of paving gone (§1.6) |

### 1.6 A street is its own ground

World lays paving 0.4 bh thick on 1.2 bh of road base, over whatever was there.

| Blow | Mark |
| :--- | :--- |
| Stomp | A ring of cracked slabs. Each stays in its place |
| Slam, full hit | A hole with slabs tipped in all round it. Tier 1 stops in the road base, tier 2 just gets through it, tiers 3 and 4 show the soil. Only a signature shows rock |
| Thrown body | A strip with the paving gone, slabs lying tilted along both sides |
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
- **Which ground speaks:** the **hardest** layer that makes up at least **a tenth** of the depth, not the deepest one at a quarter. A tier-3 hit is only 13% into the rock, and it should sound like rock. On a street the deepest layer is soft soil, and a street should still crack.

## 2. What the ground gives back

Physics only, the same for every fighter. No meter, no bonus, no win from it (ADR 0014).

| What | The rule | State |
| :--- | :--- | :--- |
| **Footing** | A fighter standing on broken ground stands on its real shape, feet on the slope. It never slows a move, delays a press or trips anyone. The one exception already ruled stays: 6 ticks before moving, at the end of a skid in mud | Rule |
| **Skid** | Hard ground skids far, soft ground stops a body soon (rock 0.8 of the braking, soil and sand 1.3). On ice, control comes back where rock would have stopped the body, and the rest is a glide | Rock, soil, sand in the game; ice ruled |
| **Bounce** | A send still gets at most one bounce off the ground. How high depends on the ground: rock, paving and ice **1**, soil 0.8, sand and ash 0.5, snow 0.4, mud 0.2 | First values |
| **Lips and walls** | A body skidding up a crater's side flies off the lip. A wall too steep to climb stops it | In the game |
| **Cover** | A bowl at least 1.5 bh deep, or a heap, is in the way of a flat beam or shot, which digs into it first. It hides nobody: the target lock and the picture never lose a fighter in a hole | The 1.5 is ruled; Combat to confirm what beams and shots do today |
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

**The measure:** in the 15 bh round the fighters, the share of the ground that steps up or down **more than half a body within two body heights**. Beside it, the deepest point below the untouched ground.

I ran a [rough model](runs/ground-that-breaks/probe.mjs): landings scattered along one line of ground, 200 runs each, with World's cut-only craters, the game's rims and every landing a full-power one. It overstates things, because a real fight's line turns and drifts and most sends are smaller. It is good for comparing rules, not for predicting a match.

| Case | Rough share, as proposed today | Deepest | Rough share, with the two rules below | Deepest |
| :--- | ---: | ---: | ---: | ---: |
| A duel at tier 1, 30 landings | 57% | 4.1 bh | **29%** | 1.9 bh |
| A duel at tier 4, 30 landings | 65% | 11.6 bh | **36%** | 5.4 bh |
| A duel climbing from tier 1 to 4, 35 landings | 66% | 9.5 bh | **48%** | 5.1 bh |
| Pile-On, 300 slams at today's size | 73% | 15 bh | **12%** | 2.4 bh |
| Pile-On, 300 slams at the new size, tier 1 | 39% | 3.2 bh | **4%** | 0.9 bh |
| Pile-On, 300 slams at the new size, tier 4 | 76% | 17 bh | **13%** | 2.7 bh |

**The climbing duel improves least, on purpose:** each new tier digs in full, because that is the growth Orb asked for. If it reads badly, that is the first case to look at.

Craters a match are about 35 in a duel today. Pile-On can reach a slam a second.

### 3.2 The rules

**Rules 1 and 2 are to try, not settled** (Executive Producer, 21 December): they bend Orb's words quoted below. The joined toy gets a button for them and Orb's eye decides. The same goes for the smaller tier 1 (§1.2).

1. **Broken ground gives less.** A blow landing on ground already broken digs less deep, by how much of its footprint is old: all old ground gives **a quarter** of the depth (`brokenGives` 0.25).
   - A blow **bigger** than what broke it (radius at least 1.25 times) digs in full. So a fighter who has powered up always cuts deeper than the fight so far.
   - Orb's escalating repeats stay for the ones a player **means**: a body hit again while it still lies in the crater it made deepens and widens it, up to twice. Two landings that only happen to fall near each other are not a repeat. **This is narrower than the rule in the code** (`repeatCraters`, off today), which counts any landing near the middle of any old crater. In the model that version nearly doubled the rough share (29% to 53% in the tier-1 duel). Orb's words were that "each time you launch an opponent against something, the more destroyed it will be". That still holds: every landing digs a little more, breaks more and shows more, until the place reaches its floor.
2. **A place has a floor.** No spot goes deeper below the untouched ground than **twice the depth of the biggest single blow to land there** (`placeFloor` 2). A bigger blow brings its own, lower floor.
3. **A blow that digs nothing still answers.** Full dust, thrown pieces, a shake and fresh cracks over the old ones, sized by the blow. Never a hit that seems to do nothing.
4. **Nothing heals in front of the player.** No refilling, no smoothing, no mark removed inside any player's picture. If the record is full, the game merges small, old marks far from everyone, and only where the shape barely changes.

Rules 1 and 2 are settled at the moment of the blow and stored as the crater's own depth, so there is nothing new to keep in step online.

**If it still reads badly in the real game,** in this order: lower `brokenGives`; lower the slam's share; then let Pile-On's next arrivals land on the less broken side, inside the distance they already use. Its rests can already turn the course toward ground nobody has fought over (the `rest_swing` trial row). Never by moving a player or by mending the ground.

**Cut-only craters on a slope: yes.** World asked whether the floor may tilt with the hill. It may. A flat floor needs ground built up on the low side, which the plan rules out.

## 4. What stays between fights

| | During | Afterwards |
| :--- | :--- | :--- |
| **Versus** | Everything stays, for the whole match | **A rematch on the same planet keeps the damage** and starts at a fresh spot, at least an eighth of the way round. A new planet, or leaving to the menu, starts whole. Setup gets one switch: *Start on a whole planet* |
| **Pile-On** | Everything stays, through every wave. Between waves fires go out, dust clears and water settles. The shape doesn't change | A new run starts whole |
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
| 8 | Rough share near the fighters | A duel at most **half** at the end; Pile-On at most **a fifth** at any wave's end. First limits, from the model's worst case; Orb's eye on the toy sets the real ones |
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
| 21 | Same seed, settings and presses on two PCs, and through rollback | The same ground |

## 7. What I need, and what I left out

- **World:** the soil depth and beds in §1.3; rims only on fresh ground; `brokenGives`, `placeFloor`, the radius share by tier and `refill` 0 as data, each off; the tilted floor may go ahead.
- **Combat:** `blows-on-ground.md` on §1's force scale; agree the slam's and spike's shares, rock opening at 5, the bounce by ground, and what a flat beam or shot does to a lip.
- **The joined toy and Research's lab:** §1.5 first, with rock at both shapes; then §1.2's two sizes of tier 1 side by side, and §3's rules on and off after 30 hits, with a climb through the tiers.
- **Orb, one question, when there is a toy to press:** should a versus rematch keep the last fight's scars? My answer is yes.
- **Left out:** ground that hurts by itself, beyond the hazards already ruled; hiding in holes (held for the stealth fighter); any score for damage; the meteor, which keeps its own numbers.
