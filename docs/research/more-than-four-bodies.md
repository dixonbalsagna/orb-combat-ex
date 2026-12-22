# More than four base bodies: what it costs, what it buys

Research & Prototyping, 2026-12-21. Orb's question from October: "Research the impact of engineering more than four base models."

## The page for Orb

**Go to six. Keep one skeleton under all of them.** Two more than four costs about 2 to 3 percent of a week's tokens and no frame time. Going from today's one body to several costs about as much again, once. Both figures are guesses. Past six, a new body doesn't help anyone tell two fighters apart.

Two words matter here. The **skeleton** is the bones and how they move, and every punch in the game is made for it. The **body** is the shape put over it. New bodies are cheap and new skeletons are not. Today the game has one skeleton and one body, and every fighter is that body in other colours.

![Six bodies in one stance, and one body in six stances](img/six-bodies.svg)

| Body | Size, for now | Later | Fighters it could carry | Enemies |
| :--- | :--- | :--- | :--- | :--- |
| **Small** | 5% shorter | 10% shorter | The speedster, the shaper | The weak one |
| **Slim** | The same height, thinner | Same | Loupe | |
| **Middle** | Today's body | Same | The grappler | The Empress's guards |
| **Tall** | 5% taller, thin | 10% taller | Empress Orza, the stalker | The fast one |
| **Broad** | The same height, thicker | 5% taller | Grist | The big one |
| **Big** | 5% taller, thicker | 15% taller | The heavy | A boss |

The other open fighters fit on these too. Who gets which is a first suggestion, and Art can change it at no cost.

**Bolus isn't in the table. His body waits for your pick.** Some of your twelve ideas for him go on all fours, sit in a coil, have no legs or ride a wheel. **One of those would cost about 5 to 10 percent of a week's tokens, against about 1 percent for a body in the table,** because he'd need moves of his own. That's a guess, and roughly the price of two extra fighters. An idea with two legs and ordinary arms costs no more than anyone else. Pick the one you like; this is only so the price isn't a surprise.

**Fighters that players make** should choose between Slim, Middle and Broad, with sliders in between. Height stays something they earn through transformations, as you asked in November.

**What more bodies buy**
- A cast and enemies that don't all look like one person in different clothes.
- Some help telling fighters apart, and it runs out fast. The fifth body is the last one that helped in my test.
- Bodies can't do that job alone, even with twelve of them. The heavy part, the long trailing line and each fighter's own stance do most of it.

**What breaks first**
1. **Grabs and throws.** When two fighters differ in size by more than about 10%, hands miss and arms go through bodies. That's Animation's estimate, not a test, and it's why the sizes start close together.
2. **Thick chests.** Arms start passing through the chest when only the trunk gets thicker. So bulk should come from making the whole body bigger, or from something worn that the arms stay clear of.
3. **Clothes,** if each body is modelled by hand. Every jacket would have to be fitted again for every body. If one recipe makes all six, the clothes fit themselves.

**Cheap to change later:** how thick each body is, how many there are, who wears which, colours, hair and clothes.

**Hard to change later:** the skeleton, arm and leg lengths, and size once it counts in a fight. Today the fight treats everyone as the same size, so a fighter drawn bigger would reach no further and be no easier to hit.

---

## The working

Marks: **M** measured for this page, **C** cited from another director's page, **G** my guess.

### How the measuring was done

`research/body-count/` holds the scripts. They take the game's own body and all 1,181 of its poses out of the engine, change the body's size and thickness, turn it 30 degrees toward the camera as the game does, and draw it flat black 86 pixels tall. Two outlines are compared the way Art does it: 0 is identical, 1 is nothing shared, and **0.59 is the bar** (`docs/art/weight-and-line.md`).

To stand in for the cast, I put eleven rough looks on the body, each with one heavy part and one trailing line after Art's table. They are blocks, not designs. Bolus is left out until Orb picks his shape. With his old shape in as a twelfth, the scores came out within 0.02 of these.

### What bodies buy

**The best the closest two of eleven can be, all in one stance (M).** Every set of bodies was tried, with every way of handing them out. The bodies on offer were a coarse grid of 6 to 12 builds.

| Bodies used | 1 | 2 | 3 | 4 | 5 | 6 | As many as allowed |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Height 0.9 to 1.15, and thickness | 0.24 | 0.30 | 0.34 | 0.38 | **0.41** | 0.41 | 0.41 |
| Height 0.95 to 1.05, and thickness | 0.24 | 0.30 | 0.34 | 0.38 | **0.39** | 0.39 | 0.39 |
| Height only | 0.18 | 0.25 | 0.28 | 0.33 | 0.38 | **0.39** | 0.39 |
| Thickness only | 0.24 | 0.29 | 0.29 | **0.31** | 0.31 | 0.31 | 0.31 |

- **Five is where it stops.** The sixth is there for range: the heavy, a boss, and three widths for players. It isn't there to tell fighters apart.
- **Height does more than thickness.** The character toy's six shapes, all one height, are only 0.05 to 0.25 apart (M).
- **The closer sizes give up very little,** 0.39 against 0.41 at best. That's the case for starting there.
- **Nothing here reaches 0.59.** Art found the same on its own drawings: 26 of 66 pairs fall short on shape alone, and 4 of 66 once each fighter has their own stance (C, `weight-and-line.md`). One body moved from one stance to another changes by 0.42 to 0.84 (M).

**The page's own table (M).** I held Grist, Loupe, Orza and the heavy on the body that fits what's been drawn or written of them, and let the scores place the rest. It also puts the zoner on Slim, the puppeteer on Small and the showman on Tall.

| | Closest pair | Middle pair | Pairs under 0.59 |
| :--- | ---: | ---: | ---: |
| All eleven on today's body | 0.18 | 0.38 | 55 of 55 |
| On the six, sizes for now | 0.32 | 0.50 | 49 of 55 |
| On the six, later sizes | 0.36 | 0.56 | 37 of 55 |

### What each body costs

| | An extra body inside the limits | A body outside them | A second skeleton |
| :--- | :--- | :--- | :--- |
| **Art** | One row of numbers, a line-up check, one look from Orb: 0.3M to 0.5M tokens (G) | The same | A new design standard |
| **Animation** | Re-check the shared moves: 0.5M to 1M (G) | Half to one working session before any new move (C, `move-pool-sizing.md`); past 15% in limb length, its own poses (C, `fighter-onboarding.md`) | Weeks (C, `fighter-onboarding.md`). There are 1,181 poses today, 548 of them the key poses of strikes (M) |
| **Frame time** | None for having it. A fighter on screen costs about 0.18 to 0.25 ms (C, `city-view-profile-2026-12-21.md`), and the shape doesn't enter into it at the same triangle count (G) | The same | The same |
| **Memory** | About 330 KB for each body built in its colours (C, `anim_rig.gd`) | The same | More: its poses as well |
| **Tokens** | **About 1M to 1.5M (G),** near 1 percent of a week on the scale in `blender-claude-pipeline.md` | 2M to 4M (G) | **4M to 12M (G),** 4 to 11 percent of a week. Worked out below |

**One-off costs, paid by the second body and not again:**
- **The body builder has to take a shape.** It takes only colours today. The stored copies must be told apart by shape, and two sets of numbers (how deep a blow lands, and the outline the glow wraps) must follow the width (C, `forms-t0-caps.md`). It's the same job as the transformation plan's hair and girth steps. 1.5M to 3M (G).
- **Grabs and throws that allow for size:** about 3 days of Animation's time (C, `fighter-onboarding.md`). Only needed to go past 10%.
- **Size that counts in a fight:** two or three rounds of work across five or six directors, after the alpha (C, `look-profile-spec.md`).

**A shape that isn't a person, such as some of Orb's ideas for Bolus.** Two kinds, and they don't cost the same:

| | Keeps from the shared moves | Needs of its own | Tokens |
| :--- | :--- | :--- | ---: |
| **A person from the waist up:** coiled, no legs, on a wheel | The blows with hands, elbows, shoulders or head: 113 of the 165 on file (M) | The 52 kicks and knees replaced or dropped; moving, falling, landing, getting up, being thrown; the bones below the waist | 4M to 8M (G) |
| **On all fours** | None of the 165, as far as I can see | All of the above, and every blow, hold and reaction | 6M to 12M (G) |

- **How the guess was made.** Animation calls a new rig and mesh "weeks" for Art and for Animation (C, `fighter-onboarding.md`). I took 4 to 8 weeks for each of them, at 0.1M to 0.15M tokens a day. That's about what an ordinary fighter's first tier of animation works out to (5 to 7 days, 0.5M to 1.5M). Drawing the moves is the small part, at 10 to 20 thousand tokens each (C, `move-pool-sizing.md`). The large part is teaching steps, falls, grabs and the ragdoll about a body that doesn't stand on two feet.
- **It's on top of the fighter,** which is 2M to 5M whichever body it uses.
- **In between:** two legs, but an arm or a leg more than 15% longer than a person's. It needs its own poses on the shared skeleton, so it sits in the middle column above. Loose cables or a tail that only trail are about 3 days (C, `fighter-onboarding.md`).
- **He could be spared some of it.** A boss that nobody plays and nobody throws needs fewer moves than a fighter on the select screen.

**Build bodies before the match.** One takes about 30 ms to build (M, on a busy machine), which is two missed frames if it happens mid-fight. The game keeps six built bodies. Two players and three kinds of enemy already need five before any transformation, so Animation's request for twelve should go in with this.

**For scale:** a finished fighter is about 2M to 5M tokens whichever body it uses (`blender-claude-pipeline.md`). Twelve fighters are the cost. Six bodies are not.

### What breaks, in order

1. **Two bodies holding each other.** Hands are placed within 3 units, and expected to miss beyond about a 10% difference in size. Throws go next, and head-height blows at around 25%, when they aim about 17 units off (C, `size-scale-note.md`; estimates, never run). Art drew the three enemies at 0.86, 1.04 and 1.12, so the first and last are already past 10% from a player of ordinary height. That matters as soon as players can grab them.
2. **Arms through a thick trunk (M).** 169 of the 548 key poses already overlap a little today, mostly hands held against the chest.

   | Trunk and arms thicker by | 5% | 10% | 15% | 20% | 30%, arms 20% | 50%, arms 20% |
   | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
   | Poses that newly overlap | 10 | 27 | 66 | 89 | 132 | 227 |
   | Units deeper, at most | 0.7 | 1.4 | 2.1 | 2.7 | 3.8 | 5.9 |

   Animation's own table gives the same depths up to 20%, and set the limit at 15% for the trunk and 20% for limbs. Making the whole body bigger causes none of this.
3. **Longer arms and legs (M).** With the same poses, limbs 10% longer put a fist about 4 units off (worst 5.6), 15% puts it 6 off (worst 8.3), and 25% puts it 10 off (worst 13.9). The step that corrects a blow has 14 to 22 units to spend and already spends some of it on distance. So: up to 10% is free, and lengths are best left alone.
4. **Hand-made bodies.** Art plans 128 outfit parts for the first four fighters (`cosmetics-plan.md`). Fitted by hand, a shared part is done once per body. Cut from the body by one generator, it's done once.

### Cheap and dear to change later

| Cheap | Dear |
| :--- | :--- |
| Thickness, inside the limits: numbers in a file | The bones: how many, their names, their resting pose. Everything is built on them |
| How many bodies, and who wears which, before players save fighters | Limb lengths past 10% |
| Colours, hair, worn parts | A body's id, once a saved fighter names it. It has to go on meaning the same thing |
| Drawn size, inside 10% | Size in the fight: reach, hit area, balance, replays |
| | A body modelled by hand outside the shared recipe |

### Rules I'd attach

- **One recipe, one layout.** All six come from the same generator with different numbers, so clothes, outline and wounds work on every one.
- **Fighters with alike outlines go on different bodies.** Measure the pairing again when the real drawings are in.
- **Player size doesn't stack on Big.** A 15% size upgrade on a body already 15% bigger is 1.32, past Simulation's top of 1.3. Slim, Middle and Broad stay near one height, so this can't happen.
- **Small is a short adult** in proportions and face, never a child.
- **A second skeleton only for something that isn't a person:** a beast, a machine boss, the true giant. Orb's 2 of 5 on body variety doesn't ask for one now. Bolus is the exception if Orb picks a shape that isn't a person.

### Where this may be wrong

- **The eleven looks are blocks I made up.** On Art's finished drawings the numbers will move, and the first four are being drawn again. Grist and Loupe are 0.484 to 0.571 apart in the last drawings (C, `weight-and-line.md`). I'd trust the levelling-off after five more than the exact scores.
- **Outlines aren't everything.** Colour, moving cloth and faces weren't counted, and all of them help.
- **The grid was coarse.** Finer steps would raise the scores a little.
- **Nobody has fought with bodies of two sizes.** The 10% line for grabs is Animation's reading of the code. A cheap first test: one fighter drawn at 0.9, then 1.15, with the feet, grip and contact checks run.
- **The token figures are guesses,** because no body has been made yet. The Blender spike on Grist gives the first real one.

### What I'd do next

1. Put the six on Art's line-up sheet beside the twelve, as grey shapes, before the first body is modelled.
2. Have the Blender spike's body recipe take size and thickness from the start.
3. Keep the drawn sizes between 0.95 and 1.05 until grabs allow for size.
