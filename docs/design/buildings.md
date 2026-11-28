# Buildings in a fight

Owner: Game Design. Date: 2026-10-12. **Paper only.** Nothing here is built or run by me, and **every number is a first value.** The measures are World's (`docs/world/destruction-hook.md`). Co-op is not designed here.

**Orb,** 2026-10-12: "realistic building destruction is absolutely a priority... smashing opponents through multiple buildings is climactic, catastrophic, visually appealing, and part of the gameplay hook."

**What World found.** A body hits a building 1.35 times a match, though 40 of 118 buildings fall, nearly all to blasts and beams. Three things are missing: escalation (a tower is punched at every tier), structure (a body clears a whole floor) and time (a collapse is one tick). And fights leave town inside a minute, because the commonest launch hauls the target to open ground.

## 1. The ladder: what each tier does to a building

World's second experiment, taken, with one addition for houses.

| Tier | A house, under five floors | A tower | The chain |
| ---: | :--- | :--- | :--- |
| 1 | **He goes through it** | **It holds him.** The face breaks and he comes back off it: the wall slam (§2) | One tower, or two houses |
| 2 | Through | He punches one tower. The next holds him (towers re-ruled in §6.1) | 2 |
| 3 | Through | Through | 3 |
| 4 | Through | Through, and the breach is most of the building's width | 4 |
| A finisher | | | 5 |

- **So the first minute already breaks buildings.** A house comes apart at tier 1, and a tower shows the hit. "Through several towers" is what the late tiers and the finisher are for, which is where Orb puts it: the climax.
- **A house counts as half a link** of a chain.
- **The duel of perfects** (`brawl-second-pass.md` §14, the tenth round) ends in an amplified knock-back that meets buildings as if the sender's tier were one higher for every two levels the duel reached, up to a finisher's.
- **The lodge.** The last building of a chain takes what is left of the launch. He ends inside the breach, held for 0.5 s at tiers 1 and 2, 0.7 s at tier 3 and 0.9 s at tier 4 and in a finisher. That building takes the rest of the launch as one more hit. The hold is part of the launch, so it is inside "except in knock-backs".

**What a tier-1 hit on a tower must show,** since it doesn't go through:
1. The face breaks over the floors he covers, and glass goes from the floor above and the floor below: three or four floors of damage, readable at the fight's zoom.
2. He is seen to stop in the wall, for about 15 ticks, before he comes off it.
3. Debris and dust fall to the street for at least a second.
4. **The mark stays** for the match, and the building is weaker for it. Three walls on one tower and the fourth launch goes through.
5. The building is heard to take it.

## 2. Three rules for buildings

| Rule | Ruling | First values |
| :--- | :--- | :--- |
| **The wall slam.** A launched body that meets a building which holds him | **Yes.** It turns a launch at tier 1 or 2 into a play: aim at what you can't break. A floor that is punched gives no slam | He takes twice the building's hit. He is staggered at the wall for 24 ticks. And the attacker has the first move: he can't start an approach until 45 ticks after he is free (`brawl-second-pass.md` §14). World's "free rush" is that first move, and not a blow given for nothing |
| **The falling stack.** A collapse takes seconds, and what stands under it is hurt | **Yes.** It is the largest single step toward what Orb describes | A tower comes down over at least 2 s. It warns for at least 1.5 s first, by sound and dust, and always for 0.6 s longer than any hold a fighter there is in. Under it: 6 damage for each floor that lands on him, 100 at most, and he is buried for 0.5 to 1 s. It hurts only the fighter it was aimed at (§6.3, re-ruled 2026-10-16; it hurt either fighter) |
| **Cover from a beam.** A standing building in a beam's line takes it for him | **Yes, with beams in depth, and not before.** Along a street a beam's line is clear, so there is no cover to take until a beam can be aimed across the band. And it must never make a fighter safe for good | A beam of tier 1 or 2 is stopped while the building stands, and carves it stage by stage. At tier 3 it cuts through after 1 s. At tier 4 it cuts through at once, at 0.7 of its power. The people inside are on the firer's account |

- **The fighter who cares pays for all three.** A wall slam into a full tower, a stack brought down, a beam through cover: the people inside cost him, as every person he kills does (`hero-forms.md` §7). He can still do each one. That is the Protagonist as Orb wrote him: he fights to protect, and his fixation on the fight breaks things.
- **A drifting brawl still never damages a building** (`depth.md` §2). Flights do: a launch, a throw, a rush that ploughs.

## 3. Aiming for it, and staying in town

**What a launch through buildings is worth.**
- **Damage.** Each building he goes through hits him, the lodge takes the rest, and a wall hits him twice over. The band: a launch through one building is worth at least half again a launch across open ground, and a full chain at least double.
- **The mood,** which already takes more for a building launch and a chain.
- **Nothing toward the finisher** beyond what any launch gives. The pay is damage and the sight of it.
- **For the Anti-hero,** his Pride for a building levelled, as planned.

**The player's stick is a vote that wins.** When he launches with the stick toward a side, and a building stands on that side inside the launch's reach, the planner takes the building if a plan to it exists. The planner's own taste decides only when the stick is neutral. So a player sets a launch up by where he drags the brawl first, which is what the nudge and the depth rules are for.

**The AI votes by its care.** A fighter who cares takes a building only when nobody is in it, or late and behind. A fighter who doesn't takes it when it is there.

**What the share of buildings taken means** (ruled on Encounter's town levers, 2026-10-13). QA's band of 35 to 60% averaged two personalities, and with both cares at 0 it read one of them. "Preferred" means taken. So the share is read by care, in two rows (§4). `bruntPrefer` stays at 40, where a fighter with no care takes a building in reach 97 times in 100. The 35 to 60% band is retired. Bodies into buildings read 3.58 a match from a crossing on 12 matches, against 4 to 8. That is read again on QA's 100 matches before any lever moves. The ladder's wall slam then makes a tier-1 building a play, and is the next step if it is still short.

**What keeps a fight in town, without pinning it.**

| Today | The rule | Whose lever |
| :--- | :--- | :--- |
| The commonest launch hauls him 13,200 units to open ground, and is paid for distance and for a new biome | **A launch along a street stays in the street.** In a settlement it lands inside it, 3,000 to 4,000 units on, while a street runs that way. The distance bonus is halved in a settlement, and the new-biome bonus is paid once in 60 s | Encounter |
| A building launch is 5 to 9% of launches | With a building on the line and no stick held, it is preferred from tier 2. With the stick toward it, it wins | Encounter |
| The hero's lure leads every fight out | It stays, since it is his care. It pulls by the people near, and not by the buildings. The Anti-hero's care pulls the other way. **Where the fight is becomes a tug between the two,** and a player takes it either way with his nudge | Encounter, with the care values |
| A fight that starts in open country never sees a building | Nothing forces it to, and the planet is the arena, but on a planet a soft pull now brings it to a place (§15's addendum) | Encounter |

## 4. QA's rows

| Row | Today | Bound |
| :--- | :--- | :--- |
| Bodies into buildings a match, from a start in town | 1.35; 2.5 from a crossing | 4 to 8 |
| Launches that take a building, in a settlement | 5 to 9% | **By the sender's tier (2026-10-31, `docs/world/ring-any-angle/game-design.md` §15): 15 to 25%, 25 to 40%, 40 to 55%, 50 to 70%.** It was 15 to 30% |
| Buildings crossed a match, from a start in town | | 6 to 12 (§15). A chain is one send in the row above it |
| Launches that end in a building, every launch from the default start | 10.4% at `bruntPrefer` 40 | **4 to 15%,** where it was 4 to 10% (ruled 2026-10-15). Orb has made destruction a priority, and the lever is doing what it was set for. The settlement row above is the one that matters |
| Fight time within 1,500 units of a building, from a start in town | 15%, or 41% and falling | **20 to 35%** on a planet (2026-11-01, `docs/world/ring-any-angle/game-design.md` §15's addendum); it was 30 to 50% |
| Fight time outside every settlement | | At least 25%: the fight isn't pinned |
| A tier-1 body through a tower | | Never (hard) |
| A tower hit at tier 3 or 4 with the strength to punch it | | He goes through (hard) |
| Every chain ends in a lodge, held 0.5 to 0.9 s | | Every time (hard) |
| Wall slams a match | | 2 to 5, now that a knock-back aims at a wall (2026-10-31, `docs/world/ring-any-angle/game-design.md` §15). It was 1 to 3 |
| Chains of two buildings or more a match | | 0.5 to 2, at tier 3 and up |
| A tower's collapse | One tick | At least 2 s, after at least 1.5 s of warning (hard) |
| A fighter hurt by a falling stack | | 0.2 to 1 a match. It should be rare and remembered |
| A launch through one building against one across open ground; a full chain | | At least 1.5 times the damage; at least 2 times |
| With the stick toward a building in reach, the launch takes it | | At least 90% of the times a plan exists |
| With no stick, a building in reach is taken by a fighter whose care is 0 or less | 97% at `bruntPrefer` 40 | At least 80%: "preferred" means taken |
| With no stick, a building in reach is taken by a fighter who cares, while people are inside | Not read: both cares are 0 today | Under 35% |
| The collateral budgets, the people lost in a match, the match's length | In band | Their bands. More fighting in town will press all three, and they are read first |

### Ruling on Encounter's window 2 (2026-10-17, main 20b95092)

**No lever's weight moves. Two bands move, three rows are re-based, and the one row still under waits for the new sources of bodies into buildings.**

| Row | Read | The ruling |
| :--- | ---: | :--- |
| Launches that end in a building | 11.0% | **Its band is already 4 to 15%** (ruled 2026-10-15, the table above). QA's runner still reads 4 to 10, and moves to 4 to 15. It passes |
| Building brunts as a share of all launches (`balance-targets.md` §5b) | 12.1% | **4 to 15%,** for the same reason. The 10% top was set while collateral ran high (§18). Orb has since made destruction a priority, and the collateral bands still hold |
| Halted journeys | 38.4% | **Re-based on journeys that end on the ground,** not all journeys. A launch that ends in a building can't halt on the ground, so more brunts take from the denominator. 38.4% of all is about 43% of ground journeys. The band stays 40 to 60% |
| Long launches (1,500 units or more) | 28.8% | **Re-based on launches that don't end in a building:** a brunt stops a launch short by design. 28.8% of all is about 32% of those. The floor stays 30% |
| Flights off a crater's lip a minute | 0.47 | **Its floor goes from 0.5 to 0.4,** since the launches buildings now take are launches the craters would have had. It failed narrowly before this window too (0.36 and 0.44 on older baselines). The top stays 2.5 |
| Bodies into buildings a match | 3.30 | **The band stays 4 to 8, and no lever moves.** Encounter found the vote spent: the ceiling is how often a plan into a building is offered. The sources that add bodies are ruled and coming: power sends through towers and the lodge (§6.1), the inside chain (§7.3), plain sends lodging from tier 3, throws into walls (`grapple.md`), the choreographer's bend toward a building (`launch-anywhere.md` §6), and World's more offers. If it is still under once those land, the next lever is World's offer count, never `bruntPrefer` |

- **The collateral bands are read first,** as always. If people lost or front-row structures go over, the brunt share's top comes back to 10% before anything else moves.

## 5. The order, and what it asks

1. **The ladder and the lodge** as data (World's first window), with the wall slam, which is a rule on the same hit.
2. **Holes the size of the hit,** so a punch leaves a floor with a hole and not a missing floor (World).
3. **The collapse that takes seconds, and the falling stack** (World, with Rendering's and Audio's warning).
4. **The planner's side,** with Encounter's work on using the planet: the haul, the bonuses, the stick's vote.
5. **Cover from a beam,** with beams in depth.

| Who | What |
| :--- | :--- |
| World | Steps 1 to 3; the house's half link; a building that remembers its walls |
| Encounter | Step 4; the first move after a wall slam; the AI's vote by care |
| Combat | The stack's damage number, and the wall slam's |
| Rendering, VFX, Audio | The five things a tier-1 hit shows; the warning before a collapse; the lodge |
| Camera | A chain through buildings, and a collapse, held in frame |
| Legal | The collapse through the flash check |
| QA | §4 |

## 6. Orb's answers (homework 5, 2026-10-16)

Orb's words are in `docs/ep/vision.md`, "Orb answers homework 5". World, Rendering and Encounter build from this section. Where it differs from §1 to §3, this section wins.

### 6.1 Towers are earned by power (5b)

Orb: early, "a well-earned power hit could send an opponent through the side of a skyscraper and they recover inside", and at max power "the same hit could launch the fighter through three skyscrapers, causing them to pancake-collapse, then propelling into a crater that levels nearby skyscrapers".

- **A power send is one the attacker earned:** a launch (B in an opening, or a charged heavy at full), a finisher, a perfect B's ender, the duel of perfects' send, or a beam struggle's overwhelm.
- **Every other send is a plain send:** a knock-back, a throw, a blast's push, or a rebound off a wall.
- **Repeats escalate** (Orb, homework 30, `rulings-2026-10-18b.md`): a send into a building already marked meets it one tier higher for each mark on it, up to two. A send into ground already cratered deepens and widens that crater rather than digging a new one beside it.

| Tier | A power send into towers | A plain send into a tower |
| ---: | :--- | :--- |
| 1 | **Into the face.** He breaks the face and is held embedded in it, still in view, and recovers there (§6.4). Lodging deeper inside the floors comes after Alpha, with the interior chain (re-ruled 2026-11-20) | The wall slam (§2): it holds him |
| 2 | Through one tower, and into the second | The wall slam |
| 3 | Through two, and into the third. The two he went through are cracked at the core (§6.2) | Into it |
| 4 | **Through three, which pancake,** and on into the ground beyond them: **a crater whose blast levels the towers near it** | Through one, and into the second |
| A finisher | As tier 4, through four | |

- **This replaces §1's ladder for towers.** Houses are as §1: through at every tier, as half a link. §1's five things a tier-1 hit shows now belong to the wall slam.
- **The pancake.** Each tower he went through at tier 4 comes down floor onto floor from the breach up. They fall in the order he went through them, 0.3 s apart, each over 1.5 to 2.5 s. The breach is their warning, and no fighter is under them to be hurt (§6.3).
- **The crater beyond.** The send ends on the ground past the last tower in a crater of a tier-4 impact (World's size). Its blast brings down every tower within 1,200 units of it as a falling stack, with §2's warning.
- **The budget still holds.** The collateral window and ceiling go by the highest tier, and the chain spends them. When they are spent, the director picks sends that miss buildings, as now. **World's ask:** the tier-4 budget leaves room for one full chain, pancakes and crater, the first time a match reaches it.

### 6.2 The three rules (5c), all confirmed

- **The wall slam,** as §2: twice the building's hit, a 24-tick stagger at the wall, and the attacker's first move (he can't be approached for 45 ticks after he is free).
- **Cover from a beam,** as §2, with beams in depth and not before. At tiers 1 and 2 a beam is stopped while the building stands, and carves it. At tier 3 it cuts through after 1 s, and at tier 4 at once, at 0.7 of its power.
- **The falling stack: crack the core, a clear warning, and it comes down.**
  - **A tower's core cracks** from a power send through it at tier 3 or more (§6.1), a beam that carves through its middle third, or its fourth mark (§1's marks).
  - **The warning** lasts at least 1.5 s, and always 0.6 s longer than any hold a fighter there is in. The crack is heard, dust jets from the floors at the crack, the tower leans a few degrees, and windows burst up its face.
  - **It comes down** over at least 2 s.
- **The live picture-in-picture of a dodged beam hitting a tower** (Orb's note to 5c) is Camera's to propose.

### 6.3 A falling building hurts only the fighter it was aimed at (5d)

- **The fighter it was aimed at** is the target of the blow that cracked its core: the one sent through it, or the one the beam was fired at. If he is under it, he takes §2's damage (6 a floor, at most 100) and is buried for 0.5 to 1 s.
- **Nobody else is hurt by it:** never the attacker who brought it down, and never a guard.
- **The people in it and under it** are on the account of whoever cracked it, as every casualty is.
- This replaces "It hurts either fighter" in §2.

### 6.4 Lodged in a building (5f): two versions, as switches

Orb plays both before choosing. The switch is `lodge.mode` in World's data. Both start the same way: the last building of a chain takes the rest of the send, and he is inside the breach.

| | **Brief** (`brief`, the default, and §1 as it was) | **Pinned** (`pinned`) |
| :--- | :--- | :--- |
| **Who is held, and for how long** | Only the lodged fighter: 0.5 s at tiers 1 and 2, 0.7 s at 3, 0.9 s at 4 and in a finisher | Only the lodged fighter, longer: 1.2 s at tiers 1 and 2, 1.5 s at 3, 1.8 s at 4 and in a finisher |
| **What lodges** | A power send's last building, and a plain send into a tower from tier 3 | The same. **Also any knock-back into a tower, at any tier,** in place of the wall slam: the reward for knock-back attacks Orb asked for |
| **The attacker** | Free. The lodged fighter's way back is the return rule's (Encounter's tell and approach) | Free, with **the barrage window.** While he is pinned, the attacker's energy at range (bolts, blasts, the barrage signature) can't miss him, is worth 1.5 times, and carves the building with every shot. A barrage's volleys come twice as fast |
| **His way out** | When the hold ends, out of the breach the way his stick points | When the hold ends, or sooner: a perfect block on a shot bursts him out of the breach toward the attacker, as a deflect does |
| **The building coming down on him** | Only if it was aimed at him (§6.3) | The same. A barrage that cracks the core brings it down on him |
| **Why** | Fast: the fight never waits for a lodge | Knock-backs pay: a knock-back into a tower opens the heaviest barrage in the game |

- **Control comes first.** The hold is part of the send, so it is inside "except in knock-backs". At 1.8 s the pinned hold is the longest in the game. That is the version's cost, and why it is a switch.
- **The AI** at medium uses the barrage window in 60% of pins.

### 6.5 QA's rows for this section

| Row | Bound |
| :--- | :--- |
| A power send at tier 1 into a tower | Held embedded in the broken face, every time (hard; re-ruled 2026-11-20) |
| A power send at tier 4 with three towers on its line | Goes through all three, and all three come down (hard) |
| A falling stack hurts anybody but the fighter it was aimed at | Never (hard) |
| The holds, in each mode | As the table (hard) |
| Pinned: the attacker lands energy on the pinned fighter | In at least half of pins |
| The median match length, pinned against brief | Within 15 s |
| The first tier-4 chain of a match, when there are three towers on its line | Plays in full (hard, while the budget is World's ask above) |

## 7. Orb's notes: ragdolls, recovery and the chain inside a tower (homework 23, 2026-10-16)

Orb said §6 "Sounds right", and added this note (`docs/ep/vision.md`): "entertaining ragdoll physics-based combat should be a goal, rule-of-cool always takes precedence, player agency should always be respected but when rule-of-cool demands it, the fight choreographer should determine the direction the fight takes." Recovery should come "in a reasonable amount of time", bigger blows should send fighters "flying backwards", and "skidding in midair" should regain control and show velocity. A launch into a building's side can go through the floor inside, bounce off the ceiling and crash down through the next floor. "The fight choreographer should always be aware of cool scenarios as the fight progresses and use the combat alchemy system to choose emergent combat situations."

### 7.1 Ragdolls, and who decides where a body goes

- **The ragdoll is the look, and the sim's journey is the truth.** A sent body's path is the knocked-about journey (`balance-targets.md` §20): deterministic, decided by speed, angle and surface. Animation's physics hangs the limbs, the tumble and every impact on that path, and never moves it. So it is entertaining to watch, and every replay is the same.
- **Bigger blows send him flying backwards.** A send leaves along the blow's line, away from the attacker unless it is aimed up or down. Its speed comes from its power (`launch-anywhere.md` §4). From a power of 0.8 he tumbles head over heels, ragdolled, rather than sliding upright.
- **Agency first, then the rule of cool.**
  - With the stick held, the player's direction wins, and the choreographer may bend it by up to 30° inside its kind toward a cool target.
  - With no stick, the choreographer picks, by combat alchemy's score: a building's face, the chain inside a tower (§7.3), a ridge, a crater's lip, the open sky.
  - It never turns a send back against the stick (`launch-anywhere.md` §6).

### 7.2 Getting control back in the air: the brake and the midair skid

Orb's hold to brake stands (`agency-pass.md` §4, on LT). Here it is re-ruled so recovery always comes in a reasonable time.

| | The rule | First value |
| :--- | :--- | :--- |
| **When he can start it** | Once the hit has read: sooner after a light send, later after a full launch | From 8 ticks (power 0.55 or less) to 20 ticks (power 1 or more) after the send. Never later, except for the set pieces below |
| **How long it takes** | The brake slows him at a fixed rate. He has control again when his speed falls under a third of the send's | At most 0.6 s of braking, even from the hardest send. So he is back in control within about 1 s of being launched, if he brakes at once |
| **Its cost** | Ki, as before: 20 a second held. **With no ki it still works, at half the rate.** Never denied: Orb's "no strict caps" | |
| **Air sense** | A fighter sent by a kind of launch already marked on him (`launch-anywhere.md` §5) can start braking 25% sooner for each mark | |
| **Steering** | Free: the stick bends his path by up to 15°, as before | |
| **The control** (ruled 2026-10-17) | **LT held while sent: `stanceMask` bit 8, the manoeuvre stance's hold** (`docs/controls/lunge-control.md` B4). A tap of LT at a contact stays the tech. On Simple and on touch, which have no LT, **Guard held while sent** is the brake (Controls' first mapping, `agency-input.md` 4a). No new intent bit | |
| **Its start, for any send** | By the send's power (`launch-anywhere.md` §4). A send with no launcher's power (a knock-back, a throw, a blast's push) counts its speed over a full launch's speed as its power, at most 1. The window is measured from the send. It replaces the 20-tick lock after the last hit | Straight-line between 8 and 20 ticks |
| **Who builds it** | **Simulation:** the brake in a sent fighter's flight (the rate, the ki, the half rate with none, control back under a third of the send's speed, the start window, air sense) and an `air_brake` event (start and end, the reason, the speed, the direction) for Animation's skid. **Controls:** the read, as above. **Encounter:** the AI's use, 20, 50 and 80% of its chances by level, as before. **Animation and VFX:** the skid and its trail, from the event | |
| **Never** | On a finisher's send, a crippling blow's send, a hard impact (`agency-pass.md` §7), or inside the chain of §7.3 until it lodges or leaves by a face. These are set pieces | |

**The midair skid** is how the brake looks and sounds, and it shows his speed.
- He turns to face along his flight with his arms and legs braced against it, as if digging his heels into the air.
- An air trail runs behind him. Its length shows his speed, so a long skid reads as a big hit.
- Clouds and dust he passes ripple and part.
- The sound rises with his speed and drops as he slows.
- It ends in a catch pose when control comes back.
- The camera keeps the trail in frame.
- **A stronger send skids further,** since the brake's rate is fixed. That is the velocity Orb asked to see.

### 7.3 The chain inside a tower: floor, ceiling, floor

- **When a power send enters a tower's face** at 15° to 60° up or down, the body goes on inside along the floors.
- **Each slab he meets is a contact,** by the knocked-about rules (a bounce between 40° and 70° keeps its share of speed). A slab breaks when the send's effective tier is high enough for it. **A slab that holds is a bounce when he meets it at 900 or more and between 40° and 70°; slower or shallower, he lodges on it** (2026-10-18, `rulings-2026-10-18.md`).
- **A broken slab collapses locally:** the floor gives way over two or three bays and its debris falls to the floor below, never a whole floor vanishing. Each one counts as half a link of the chain (§1).

| Effective tier of the send | Inside the tower |
| ---: | :--- |
| 1 | He breaks no slab. He lodges on the first floor and recovers inside (§6.1) |
| 2 | Down (or up) through one floor, and he lodges on the next |
| 3 | **Orb's picture:** through the floor, up off the ceiling (breaking it), and down through the next floor, then he lodges |
| 4, or a finisher | Up to five slabs. Then the tower's core cracks, and it comes down as a falling stack, aimed at him (§6.3) |

- **The journey's bounds hold:** at most 8 contacts and 4 s from the first contact. Past either, he lodges where he is.
- **The chain's values** (ruled 2026-10-17, for Animation's `docs/animation/ragdoll-physics-paper.md` §4 and §5):
  - **a ceiling contact** reverses him and keeps 0.4 of his speed, and the ceiling collapses locally (Orb's "bounce up and off the ceiling (also collapsing it)");
  - **a floor he goes through** keeps 0.7;
  - **a floor that holds** is a bounce, by the ground's bounce rules turned to the slab;
  - **at most 5 contacts** in a chain, the slabs inside only (the face counts toward the journey's 8), and **at most 3 of them bounces;**
  - **the next tower's link** plays only if he leaves by the far face with 900 or more of speed left. If he lodges, the first tower is the chain's last link, and the planner predicts the inside chain before it plans any later link;
  - **the face's stop:** 15 ticks, as §1 has it;
  - **a cap of 2.5 s** of ragdolled time from the face to the lodge, or to leaving by a face, inside the journey's 4 s;
  - **the brake is off inside the chain.** It returns once he lodges (and he recovers inside after the lodge's hold) or once he leaves by a face;
  - **the ceiling is reached from effective tier 3.** At tier 2 he goes through one floor and lodges, and at tier 1 he lodges on the first.
- **Rule of cool:** with no stick, or within the 30° bend, the choreographer takes an inside chain when a tower stands in the send's kind and the angle fits. It is a high score in combat alchemy.
- **The camera** cuts to the tower's cutaway, or holds it from the street. That is Camera's, with Rendering's open floors.

### 7.4 QA's rows for this section

| Row | Bound |
| :--- | :--- |
| The brake can start within 20 ticks of a send, set pieces apart | Every time (hard) |
| Braking at once, he has control within 1 s of the launch | Every time (hard) |
| With no ki, the brake still works | Every time (hard) |
| The inside chain's slabs, by effective tier | As the table (hard) |
| A sent body's path the same on every replay, ragdoll or not | Every time (hard) |
| Inside chains a match, in matches with three or more fights in town at tier 3 and up | 0.3 to 1.5 |

## 8. The launch's cheaper choices (2026-11-07, Encounter's launch-cost park)

Encounter's answer-keeping cuts take the launch tick from 11.5 to 10.8 ms. These five would save more but change which building gets chosen. **The golden moving is fine. A worse choice isn't.** Sends are at the bottom of their band (3.95 against 3 to 6 from any start), so no cut may cost them.

| Cut | Ruling | Why |
| :--- | :--- | :--- |
| **Aim at most 3 buildings** | **Yes.** The 3 with the best cheap score, keeping **at least one a side** when each side has one, so a player's stick always has a building to choose | Only 3 launches in 12 aimed more, and the 4th to 6th in the cheap order rarely win |
| **World's preselect, 2 a side to 1** | **No** | It takes away each side's fallback when its best building has no arc, which is exactly the send that's short |
| **One flight across the aim arcs** | **Yes,** if it plans as many buildings as today | Which arc carries him matters less than whether it hits. **The check:** on QA's city seeds, the share of aimed buildings that get a plan, and buildings crossed per send, hold within noise |
| **The haul force estimated, not flown again** | **No** | The landing is what the plan scores: a town visit, sea to land, a cliff. An estimate that lands somewhere else means the feed explains a launch that didn't happen. 0.6 ms on some launches isn't worth that |
| **Reject buildings by the cheap score before aim** | **Yes, only as a bound that can't change a pick.** A building is dropped only when its cheap score plus the largest noise it could draw (the uniform 0 to 8) can't beat the best candidate already in hand. **It counts as offered for the pity counter,** as it was in reach and lost, so the drought clock runs as today | The pick is the same. Only the random stream from then on moves, which isn't a design change |

- **The three yeses land behind one switch** for a single QA read of the city rows, off then on, on the same seeds. The rows are sends into a building, places visited, and buildings crossed per send. If none falls beyond noise, the switch goes on and then goes away.
- **Simulation regenerates the golden** when they land.

**2026-11-07, on Encounter's launch-cuts park: the cheap-score bound is dropped.** It dropped no building in 72 launches (360 aims), crowded hero launches included, because the most a building could score carries the drama cap, the pity ramp, the stick's and town's bonuses and the noise's 8, and the villain has no bound at all. A cut that never fires buys nothing for its code and the keyed noise. **The cap of 3 and the one flight stay,** and the noise stays as it is (not keyed by candidate). The pity counter is as today. QA's off-then-on city read is unchanged.

## 9. Towers at tier 1, and crater width by tier (2026-11-15, World's `destruction-a1.md` and `pending/wall-hold-on/`)

**(1) Does a tier-1 send punch through one tower? No: `towerPunches[0]` stays 0.**
- **At tier 1 a tower holds him.** That's the wall slam, and he stays at the face, which is the fix for Orb's "ping pong ball". **The building remembers,** so the second and third sends bring it down, tier for tier.
- **Why:** power has weight, and escalation has to read across tiers (P3's exit). It also matches the energy model: a base send has about 4.9 of energy against a low tower's 5, so it goes through houses and stops in a tower (`power-scale.md`'s table). If tier 1 punched towers, tier 3's going through them would mean nothing.
- **Houses:** a tier-1 send already goes through houses, so repeats rarely matter for one. `repeatMarks` 2 applies to every building alike, and no rule of a house's own is needed.
- **Split the key** (World's risk): the building memory goes on, but **the old crater repeat on gen 1 and 2 worlds stays off.** Nobody asked for craters that widen on the hand-made arena, and it would be a visible change before GW1a. The globe's crater repeat keeps its own switch.

**(2) A-WORLD-06, crater width at the top tier (X-14 asks about 3 times).**

| Path | The numbers |
| :--- | :--- |
| **With the energy model on** (it lands in GW1b, A-ENERGY-04), the path that counts from then on | **No tier table. The model decides:** radius 160 × √E with E = 4.94 × 12.25^level. From a fresh base fighter to the top tier at full power that's **356 to 1,244, 3.5 times.** Tier for tier at equal power it's **about 2.7 times** (tier 4's level is 0.8 above tier 1's) |
| **With the model off** (old arenas, tests, anything it doesn't cover) | **A tier table of energy multipliers: 1, 2.1, 4.3 and 9** for tiers 1 to 4. That's radius 1, 1.45, 2.07 and 3.0 times, replacing today's 25% a tier (1.32 times at tier 4). Shots take the same table in place of their flat 2.2 |

**World's check** asserts:
- **with the model on:** fresh base to top tier at full power, at least 3 times (it reads 3.5); tier for tier at equal power, between 2.5 and 3.5;
- **with the model off:** the table's 3.0 at tier 4, within 5%.

**X-14 reads the model's path.** "3 times at the top tier" means the escalation a player sees across a match, from a fresh start to a fully powered top tier.

**Shots, with the model on (2026-11-15, World's `crater-tiers.md`):** a shot has no speed for the model to read, so **it follows the model through the fighter's level, as a beam's groove does:** its crater energy is its kind's own base (today's value, taken as level 0) × 12.25^level. That's 3.5 times the radius from a fresh base fighter to a full top tier, the same escalation as bodies and beams. **The tier table (1, 2.1, 4.3, 9) is for the model off only.**

## 10. Which wall a knock aims at, with `plans.everywhere` (2026-11-15, World's `pending/everywhere-knock/`)

**The finding.** With the plan streets on, the lane has no front-row wall beside the fight. The knock takes the nearest wall **along the line** inside the 2,212-unit depth window, and that's typically 1,700 to 1,900 units **deep in the background** (`DirLaunch._wall` orders by distance in x and ignores depth).

**Ruling: depth weighs in, and the knock stays inside its 20° bend.** A knock may aim only at a wall **inside a 20° cone around the blow's own line**, in the ground plane: a wall's depth off the line is at most tan 20° (about 0.36) × its distance along the line. **Among the walls inside that cone and within reach, it takes the nearest by true distance.** No wall in the cone means no wall aim: the knock flies its own line and hits whatever stands on it, or nothing.

- **Why:** a launch goes the way of the blow, and the director may bend it at most 20° toward a dramatic target (`overnight-2026-11-08.md` (a)). A wall 1,800 deep and 500 along is 75° off the line. It reads as a fighter flung off into the background, which is the bug half of Orb's ping-pong split ("background ricochets on unrealistic paths"), not the feature.
- **The player's lean counts:** the cone is around the blow's line, and that line carries whatever depth the stick gave the blow. Leaning toward a tower bends the line toward it, and the cone follows.
- **Pressing the fight into the city** (Orb, 11-06) is the street turn: Camera turns the shot so a street's front row lies along the line. It's terrain-plan step 7, not a knock aimed into the background.
- **Data:** `launch.json` `wallCone` 20 (degrees) and `wallBy: "trueDistance"`. The depth window `lanes.json z_back` stays the outer limit.
- **QA's row:** knocks aimed at a wall more than 20° off the blow's line, **0**.
- **Encounter builds it after GW1a.**

**The cone governs every launch, not only knocks (2026-11-15, Encounter's `pending/wall-cone/` finding).** The launch planner offers a candidate with a target (a BUILDING SMASH in any row, a MOUNTAINSIDE, any aimed send) only if its target lies **inside the same 20° cone around the blow's line,** in the ground plane, with the stick's lean in the line. Outside it, the candidate isn't offered. That's ruling (a)'s 20° bend applied to every send. Knocks were off in main and in Orb's 9 November build, so the planner's in-any-row smash is the likely source of the background ricochets: the bug half of Orb's ping-pong split. **A GW1b rider. QA's row:** launches aimed more than 20° off the blow's line, 0.

**Two readings and a risk on Encounter's launch cone (2026-11-15, `pending/launch-cone/`):** on Orb's 9 November data, 26 of 37 aimed launches went more than 20° off the blow's line (the worst 140°), and with the rider 0 of 18.
1. **Confirmed:** the blow's line is the line before any turn of the world, so a launch's own swing turn is capped at the cone. The swing's other causes (the chase, the brawl, the story) still turn the world.
   - **Amended 2026-11-28 (brief 3):** behind `swing.json` `landmark.enabled`, a launch with no target of its own may take a landmark swing past the cone. A launch aimed at a target keeps the cap. See `docs/world/ring-any-angle/game-design.md` §16.
2. **Confirmed:** on a plan-streets world, walking him to a front-row wall off the line is the street turn's job (§10). Walking him to a wall that's on the line still aims at it.
3. **The risk (no building offered while a running swing has more than 20° left to turn, 4 of 10 staged runs):** **measure the cone from the blow's actual line at the contact tick, wherever the running swing has got to by then. The turn still to come doesn't refuse candidates,** because reading 1 caps any further turn the launch itself adds. If nothing is in the cone, the launch flies its own line, which is always right.

**A rising lake floor onto a steep bank (2026-11-20, World's `pending/floor-rise/`):** **keep the sim's one-tick lift, uncapped.** Nobody ever stands inside terrain, and Orb's clipping complaint outranks a pop. **The view covers it instead:** a floor lift of more than 0.5 bh in one tick plays Animation's short step-up (the landing crouch's opening frames), and the camera's own ease absorbs the rest. Nothing is ever drawn inside the bank. It's rare: it needs a fighter already inside a rising floor stepping onto a 2.6-in-1 bank.

**Building memory under the energy model (2026-11-20, World's `pending/memory-under-model/`):** under the model, three sends at a tall tower (mass 15) never brought it down: a held hit does E/m of the covered floors' strength (0.11 for a send of 1.7), and one mark is worth one model tier (×1.95, then ×3.80).

**The lever is the damage a hold does: a held hit does 2 × E/m** (`brunt.json` `heldMul` **2.0**, model path only). **A mark stays one model tier, and a tower's mass stays 15.**
- **Why that lever:**
  - A held body stops in the building, so all of its energy goes into the few floors it covers. Spreading it over the whole tower's mass undercounts where it lands.
  - It matches the wall slam, which already doubles the hit on the body (`wallSlamMul` 2).
  - The mass would also change what a send goes through at every tier, and so would the collateral feeds that read it. A bigger mark would break "one tier higher" in the model's own step.
- **What it gives,** by World's arithmetic (a floor breaks when one hit's damage reaches its strength, less 25% of what it has taken):
  - **any send of 1.7 or more brings a tall tower's covered floors down on the third send;**
  - a send of 3.4 or more does it on the second;
  - a send of 7.5 or more cracks them on the first, still held;
  - and at 15 or more it goes straight through, as before.
  - Low towers already go through at one mark, and houses are unchanged.
- **§9's "the second and third sends bring it down" now holds on the model's path too.**
- **World's check:** three sends of 1.7 bring a mass-15 tower down, and two sends of 3.4 do.

**Two corrections (2026-11-20, the stand-in's `memory-under-the-model.md`):**
- **Where a base send ends at a tower: at the face, embedded in it, as the code does.** The face breaks around him, he's held there in view, and he recovers there. The other pages that said "lodges inside" are corrected (§6's tier table and QA row, `power-scale.md`'s through-buildings row, `playable-build.md`'s tower ladder). Lodging deeper inside the floors waits for the interior chain, after Alpha. **Why the face:** he stays visible (the camera's "always see yourself"), and it's the hold that fixes Orb's ping pong ball.
- **"Brought down" by the third send means its struck floors break, not the whole tower.** World's record (20, 20 and 18 floors standing; 0 of 24 towers down) is the intended look at base. **The memory shows as a hole, and the next send at that height goes through the hole** ("its floors there are gone: nothing to hold him") **into the street beyond.** That's pressing the fight into the city, earned by repeated hits. **The tower itself falls** by its own fall rules once enough floors are gone (by World's arithmetic, the 4th to 10th send at base), and **outright from tier 3 and 4** (the pancake). Power has weight: base hits hole a skyscraper, and top-tier hits level it. §9's line is to be read this way.

**M-03, a held body that brings the tower down (2026-11-20, World's proposal):** **yes, he stays held.** Under the model a body without the energy to go through gets no speed from the collapse, because the fall is the building's own energy, not his. He holds at the face for the hold, then drops with the rubble at no added speed, never carried on through it at `keepHi` into the next building. It matters once `heldMul` 2.0 goes on.

**Slower felling under the energy model (2026-11-21, Tools' `dummy-ring-scenes.md`):** the `signaturedummy` scene felled 5 buildings in 1,800 ticks before GW1a. With the model on it now takes about 3,600 ticks (43 building hits and none down in the first 1,800).
- **Mostly intended, and not a GW1b tune.** At base, a send spends only the energy a base fighter has (about 4.9 at a full hold, half that for a lit launcher), against a low tower's 5 and a tall one's 15. So a base fight holes buildings and the top tiers level them. That's "power has weight" and `power-scale.md`'s "the planet opens up as you power up".
- **What's missing is the building memory under the model,** which isn't on yet: `heldMul` 2.0 and the marks, in the wall-hold window. With them, repeated hits break a tower's struck floors by the second or third send, and the tower falls by its own rules after that (see above).
- **Tools' recount re-reads after that window:** a base signature cycle at the tallest tower brings **at least one building down within 1,800 ticks** again. If it doesn't, the lever is `heldMul`, not the model.
- **The mashdummy finding is different, and it's for Encounter:** the physics packet's rule is that a string's ender launches. If the model's force threshold now makes a base ender a knock-back, that's a regression. **A base ender should still launch, low and short.** Encounter checks whether the ender's share falls under the launch threshold at base, and Simulation tunes that share or threshold so it doesn't. Until then the recount's missing `launch` is a true finding, not a re-pin.

**Upper floors under the energy model (2026-11-28, World's `docs/world/probe-pinned-rows.md` row 6):** **yes, upper floors stay weaker, and energy stays the budget.** The mass a send has to beat is the building from the struck floors up, not the whole building, so a high hit goes through where the same energy at the base dents. A punch through a tower's top is the picture fights should make, and it gives altitude a say (pillars 4 and 7). The held hit's damage to the covered floors (§ memory under the model, `heldMul` 2.0) is unchanged. **World's check:** at the same speed, a send at a tall tower's top floors goes through where one at its base dents.

**The crown's floor (2026-11-28, World's `pending/upper-floors/`, `brunt.json` `upperMass`):** World flags that a 20-floor tower's top two floors ask a tenth of its mass (1.5), and a damaged tower asks less.
- **Yes, that's the feel:** a real send at a tower's crown goes through it. At base, a full send (about 4.9) takes the top few floors of a tall tower and is held by its body; the middle tiers punch the middle, and the top tiers go through at the base. Base clips a skyscraper's top, and the top tiers level it, which is escalation you can read. **§9's "at tier 1 a tower holds him" means the tower's body;** the crown may give.
- **The floor: the mass to beat is never less than a house's,** `power.json` `absorb.house` (1), weakened by the tower's own marks as the house would be (`max(m × share, house × memory)`). A tower's top is never softer than a cottage, so a tap that wouldn't go through a house doesn't shave a skyscraper. It only touches the last floor or two of the tallest towers and damaged tops. **No new number:** it reads `absorb.house`.
- **World's check adds a row:** a send of less than the house's mass is held at a tower's top floor, whole or damaged.

**A rock smashed in mid-air over a slope (2026-11-28, World's probe): right as built.** A smashed rock has nothing left to hold him, as with a building whose floors there are gone. Holding him where the rock was would look like floating. He drops from where he struck it with no speed from the rubble (M-03), and the slope's landing rules take it from there. A tumble of about 7 bh (538) down a steep slope is the landscape answering back. **The one wrong case** would be a visible jump in "placed at the rock": he drops from the point he reached, and a move of more than 0.5 bh in a tick is a fault.
