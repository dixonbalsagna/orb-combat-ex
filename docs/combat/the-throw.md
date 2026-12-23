# The throw: getting a body along the ground, on purpose

Combat, 22 December 2026, for the first milestone in `docs/ep/week-plan-2026-12-22.md`. Beside `blows-on-ground.md`. It comes from reading the code on main and from arithmetic (`runs/blows-on-ground/throw_table.py`). **§6 is what was run:** 54 throws on main first, then the finished throw on World's full stack. **§7 is how often it lands.** 1 bh is a body height. The poses are Animation's.

## 1. In short

1. **One press gives this throw today, and only at tiers 1 and 2:** hold the right stick **down** to its top stage beside a rival who's standing. From tier 3 the same press often slams him straight down instead.
2. **The press you'd expect, right stick *toward*, sends him through the air.** At tier 3 he lands with about an eighth of the force he left with, and at tier 4 a tenth.
3. **Smallest fix: one rule.** Held to the top toward a rival who's *on the ground*, the right stick throws him along it, at every tier. It's written and parked, off (§5).
4. **Best throw: 20° to the ground, at full power,** onto ground no steeper than 10° for 45 bh. At tier 3 that's a trench about 40 long on level rock (on paper; the real throws, on uneven ground, ran 31 to 40, §6), 4.8 bh wide and 1.5 deep just past the opening scoop, narrowing to 3 by 0.9 (§3), and the slide lasts 1.7 seconds.
5. **The thrown fighter can do nothing** from the release until he gets up. Fine for the milestone, not for later (§4).

## 2. What each press does today

**It's the same for all four fighters.** With the energy model on, a send's strength comes only from tier and power, and no kit has its own numbers for these presses.

| Press, rival standing beside you | What he does | A trench? |
| :--- | :--- | :--- |
| **Right stick down, held to the top** | Tiers 1 and 2: driven forward and down at 25°. Tiers 3 and 4: slammed straight down whenever that slam is due (once every 30 s for each fighter), otherwise the same drive | **Yes,** except when it slams |
| **Right stick toward, held to the top** | Sent across, through the air. Near trees or mountains the game may pick a nearly flat send instead, which does cut a long trench | 6 of 24 (§6) |
| **Right stick up, held to the top** | Sent up | No |
| **B held to the full flash** (0.73 s), left stick toward | The game picks: across, the drive, or a mountainside | Sometimes |
| **B held, left stick down** | The game picks from every kind of send | Seldom |
| **A, then a throw** | Across: knocked back 8 bh. Down: buried for 20 steps. Up: 4 bh | No |

- **How long the right stick's hold is,** at half power: 0.5, 0.8, 1.5 and 2.0 s at tiers 1 to 4.
- **If he's more than 1 bh up,** down is always the straight slam, at every tier.
- **B can't aim a diagonal.** The game reads the stick as up, down, toward or away.

**How often it comes up:** the drive, about once a match. On a range, far less.
- Two computers launch each other 5 to 5.5 times a match. The drive was 20 to 29% of launches when that was last counted, on older builds.
- In Orb's match of 1 November there were 16 sends, 8 of them knock-backs.
- Folded ranges are 5% of starts by chance, or 1 in 5 once Game Design's deal is in. **So Orb has to be able to press for it, and the milestone has to start on the range.**

## 3. The best landing and skid

**20° to the ground, and anything from 10° to 35° works.** Flatter runs longer, but almost none of its force goes into the bowl. At 40° and up, tiers 3 and 4 **bounce,** which breaks the trench in two. From 70° it's a slam.

**Full power, thrown at 25° (today's angle) on level ground.** At 20° it runs about 6% longer. Width and depth are Game Design's, with World's rule that no side reaches 45°. **They are the rule's size where he touches.** The scoop covers that spot, so the biggest trench anyone sees is the one just past it, a little smaller (next table).

| | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| Force | 6.3 | 12 | 24 | 47 |
| Speed along the ground, bh a second, before the game's boost to sideways flight | 27 | 38 | 53 | 75 |
| **On rock:** width x depth, bh | 2.6 x 0.8 | 3.7 x 1.2 | **5.1 x 1.6** | 7.1 x 2.3 |
| Length, bh | 17 | 26 | **39** | 59 |
| Lasts, s | 1.3 | 1.5 | **1.7** | 1.9 |
| **On soil:** width x depth, bh | 3.2 x 0.8 | 3.9 x 1.2 | 5.1 x 1.6 | 7.1 x 2.3 |
| Length, bh | 13 | 21 | 33 | 52 |

**The trench narrows the way he went.** World's parked trench does it already, by his speed. Full power at 20° on level ground, width x depth in bh:

| | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| The rule's size where he touches, rock | 2.6 x 0.8 | 3.6 x 1.1 | 5.1 x 1.6 | 7.1 x 2.2 |
| **Rock: just past the scoop, the biggest you see** | 2.4 x 0.8 | 3.4 x 1.1 | **4.8 x 1.5** | 6.7 x 2.1 |
| the end size, until 3 bh before the body | 1.9 x 0.5 | 2.3 x 0.7 | **3.0 x 0.9** | 4.0 x 1.2 |
| The rule's size where he touches, soil | 3.1 x 0.8 | 3.8 x 1.1 | 5.1 x 1.6 | 7.1 x 2.2 |
| **Soil: just past the scoop** | 3.0 x 0.7 | 3.7 x 1.0 | 4.8 x 1.5 | 6.7 x 2.1 |
| the end size, until 3 bh before the body | 2.4 x 0.5 | 2.8 x 0.7 | 3.4 x 0.9 | 4.1 x 1.2 |

- **The table follows the ground here, not the other way round.** World's first real trenches, thrown at today's 25° on uneven ground, came out 2.8 x 0.7, 3.6 x 1.0, 4.5 x 1.4 and 6.4 x 2.0 just past the scoop. The sum for 25° on soil gives 2.9 x 0.7, 3.6 x 1.0, 4.7 x 1.4 and 6.6 x 2.0. He slows while the scoop opens, and the trench goes by his speed.
- **It opens with a scoop about one and a half times as wide,** for the first trench's width of the way, and no deeper. It was written as twice. World's comes out at 1.5 to 1.7, because it can't open behind the spot he touched. That's enough to read as the start, and a longer scoop would only eat into the trench.
- **The trench runs all the way to the body** (Game Design, 22 December: [ground-that-breaks.md](../design/ground-that-breaks.md) section 1.9, "All the way to the body"). It keeps at least its end size until 3 bh before them, through the roll too, then climbs evenly to level under them. This page had a thin furrow there. It's cut behind the body, so the throw keeps its length, its hops and its stop. The heap lies past the body.
- **World's patch builds it; it hasn't landed.** Section 11 has the 96 throws with it and without it. Where the line stays put it keeps its depth until 3 bh before the body, but the slope up to them isn't dug yet. Where the ring turns under the slide, the trench bends away from where the body went, so the ring is to stop turning until they've stopped.
- **Nothing in the throw needs one constant size.** Length and time come from his speed, the ground's grip and the slope. The floor rises about 1° along the way, so it can't stop or lift anyone. The last 3 bh are steeper, up to 22° at tier 4, but they open behind the body and nobody rides them.
- **The heap he stops against** is half the rule's depth where he touched (ruled 22 December): 0.4, 0.6, 0.8 and 1.1 bh at tiers 1 to 4.

**Half power** gives nearly the length and depth of the tier below at full power.

**The slope matters most on a range,** because the throw is aimed from level, not from the ground (tier 3, rock, thrown at 25°):

| The ground ahead | Angle he meets it at | What happens |
| :--- | ---: | :--- |
| 20° downhill | 5° | A 50 bh skid, if nothing sends him off a crest |
| 10° downhill | 15° | A 45 bh skid |
| Level | 25° | A 39 bh skid |
| 10° uphill | 35° | A 33 bh skid |
| **15° uphill or steeper** | **40° or more** | **A bounce, and no long trench** |

**The downhill lines hold only once the body stays down** (World's parked fix, on with the mended trench). On today's code, a tier 3 body thrown with right stick down keeps to the ground on a 2° or 4° slope, and leaves it at 6° and 10°. There he slides about 21 bh instead of 32 to 39.

**So throw him level or downhill.** The start should face a valley floor or a shoulder: under 10° for 45 bh ahead, with no sharp crest.

**Show it at tier 3.** Tier 4 is bigger, but 59 bh is a lot to keep in one picture. About 10 bh fits ahead of a fighter in a close duel (Camera's sum).

## 4. While the skid runs

**The thrower: wait by default, and chase if you press.** It lasts under two seconds, and it's the shot Orb is meant to like.

| | Today | For this milestone |
| :--- | :--- | :--- |
| **Wait** | He's free as soon as his blow recovers | **The default.** Nothing plays by itself except his own follow-through |
| **Chase** | For 2.5 s after a send, a far press flies him after the target, at that press's usual price | Keep it. He should arrive where the skid **ends,** never on top of it. A downed rival is hit on the torso or limbs only (RL-134) |
| **Call out** | Nothing tied to a skid | One short line, **after the body stops,** so the ground's own sound has the skid to itself. Voice Lines' to write, and not every time |

**The thrown fighter:**

| When | Today |
| :--- | :--- |
| **While the stick is being held** | His chance: dodge, guard, or be more than 1 bh off the ground. A medium also stops the hold in its first half second |
| **In the air** | The brake (LT held). **It never helps here,** because he touches the ground at once |
| **While he skids** | **Nothing.** The brake switches off on the ground. The game counts a short window for an early recovery after each touch, but nothing in the fight reads it |
| **When he stops** | He's down for 0.35 s, about half a normal knock-down |

**For after the milestone, Game Design's to rule:** let the brake he already knows work on the ground. LT held while he skids digs his hands in, ends the skid about a third sooner for the same energy, and gets him up at once. No new button, and the trench shows that he did it.

## 5. The rule, as ruled and written

Game Design ruled on it the same day (`docs/design/rulings-2026-12-22.md` sections 4, 7 and 8). It's parked in `docs/director/pending/ground-throw/`: Encounter wrote it first, and Combat took it over. It's one switch, `fullSend.groundThrow` in `stick.json`, **off**.

**The press: right stick toward, held to the top stage, on a rival on the ground.** He goes along the ground, 20° to it, at every tier.

| | |
| :--- | :--- |
| **On the ground** | Within **1 bh** of it and not flying: up, staggered, lying down or getting up. Read as the stick is let go and again as the blow lands. **Either is enough** |
| **Not on the ground** | More than 1 bh up, sent (bouncing and sliding too), dropped, juggled, popped up, over the sea, or buried. These go across, as today |
| **Right stick down** | Has its own line, also 1 bh (`airBh`). The throw's is a separate number (`upBh`), so it can go to 2 later without touching this. What would bring 2 back is in Game Design's [section 9](../design/rulings-2026-12-22.md); the count behind it is in §7 |
| **Just thrown** | He can't be thrown again until he's up and in control. Until then the same press goes across |
| **The angle** | 20° to the ground over the next 2 bh. Never less than 5° or more than 45° below level, so a steep bank can't send him up and a drop can't turn it into a slam |
| **A building** | It takes the throw only if the game can reach it and its near wall is **within 10 bh** of where the thrower let go. Past that he goes along the ground, and breaks it if he slides that far |
| **A full B** | Wins over the stick, as today |
| **Pile-On, and the computer** | Unchanged. Pile-On's blows go another way, and the computer never makes this press |

- **What it costs:** toward no longer sends a rival on the ground across. A rival in the air still goes across, and B still does it too. Trees and mountains no longer take this press either.
- **The start still matters:** a range start that faces 45 bh of ground under 10° (World and Game Design).
- **The skid itself needs World's trench work.** Without it a body hops off its own trench, and 4 of 12 throws at tiers 3 and 4 stopped dead at over 1,400 u/s (§6).

## 6. What was measured

**The throw itself, with the real press** (22 December, the last measurement). Six open places on one planet, one throw at each per tier. The copy's settings, a rival standing still, the stick held to the top and let go. **All 24 went along the ground, and met it at 18 to 21°.** Slide length in bh, the middle one, then shortest to longest:

| | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| **On World's full stack:** the mended trench, and a fast body slides out | **14** (14 to 16) | **23** (22 to 25) | **36** (34 to 40) | **59** (54 to 60) |
| Game Design's plan | 14 | 22 | 35 | 55 |

- **It lands on the plan.** Nothing was tuned.
- **It keeps him down.** 23 of the 24 never leave the ground. The other, at tier 4, goes over a crest and bounces once.
- **Every slide ends slowly.** Those 23 end by the ground's own grip, at 60 to 78 u/s on the last tick. The one that bounced ends on a clock at 174. Nobody stops dead.
- **On today's trench they can.** 4 of 12 at tiers 3 and 4 hopped off their own trench, touched a third time and stopped at 1,417 to 2,481 u/s. The middle slides there were 12, 20, 31 and 54 bh, measured before the angle was fixed.
- **From 1 to 2 bh up,** if the limit ever goes to 2 (10 throws a tier): along the ground 10 of 10 at every tier, with no bounce. The middle slide is 0.94, 0.95, 0.96 and 0.98 of the same throw's from the ground, and the worst single one 0.83.
- **For the start on the range:** no crest in the first 45 bh matters more than how steep it is.

**If the trench misses the first copy:** today's ground, with only World's slide-out at 900. The same 24 throws:

| | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| Slide, bh | 12 (9 to 12) | 22 (18 to 24) | 34 (23 to 37) | 57 (43 to 63) |

- **The hops don't matter.** Every body leaves the ground, but in 19 of the 24 it's for 4 to 6 ticks in all. 46 of the 47 take-offs rise 0.4 bh or less.
- **Nobody stops over 900 u/s, but some catch on their own furrow.** That's 4 of the 12 at tiers 3 and 4, at 658, 718, 878 and 883 u/s, and it leaves some of the shortest slides. A fifth met a wall of ground at 233.
- **The smallest cure is one number of World's:** `leave.wall` in `data/biomes/contact.json`, 1.0 to 1.25, in the copy only. The furrow's lip rises 1.03 to 1.13 a unit, just over what counts as a wall. With 1.25, one of the five is left, at 658 u/s. It also lets a slide ride real slopes of 45 to 51°, which stop it today.

**Right stick down, on the mended trench:** 14, 22, 33 and 53, along the ground 24 of 24. It leaves at 25° from level, so it runs a little shorter than the throw's 20°.

**The first measurements, before the rule was written** (main's settings, today's trench): down went along the ground 24 of 24, average 8, 17, 26 and 45 bh. **Toward went along the ground only 6 of 24,** always as a flat send the game offers near trees. BUILDING SMASH came up in 5 of those 24 with no building inside 45 bh, because the game looks further than that. With the 10 bh limit (§5) that can't happen.

**Where the missing length went then** (tier 3, down, average of the six):

| | Length, bh | It costs |
| :--- | ---: | ---: |
| On paper | 33.2 | |
| At the angle he really met the ground, on that ground's grip | 32.1 | 1.1 |
| With the ground's own bumps | 28.3 | **3.8** |
| With today's trench as well | 26.4 | **1.9** |

Bumps cost the most, and they come from single crests, not from rough ground. World's stay-down answers most of them.

**A fault found on the way, in today's game and not from the throw.** On the copy's settings, a full hold started out of reach and let go about 2.75 to 3.4 bh from the rival loses its full blow and lands as an ordinary planned hit. It works from closer and from further. It's Encounter's to fix.

**100 seconds into a match, tiers 3 and 4** (six places, World's full stack):
- **Toward is the same throw:** 34 to 40 bh at tier 3 and 55 to 61 at tier 4. 11 of the 12 end by friction.
- **Down is the straight slam, 12 of 12,** with no slide at all. So once the slam is due (§2), toward is the only sure way to a long trench at those tiers.

**On steep ground they bounce off instead of sliding.** Over 40° to the ground is a bounce, and a throw never points less than 5° below level, so a slope of about 35° or more ahead is too steep. In eight real matches:

| Slope over the 2 bh ahead | Throws | Didn't slide within a second |
| :--- | ---: | ---: |
| Under 35° | 55 | 4 |
| 35 to 45° | 3 | 1 |
| Over 45° | 10 | **8** |

- **Most bounce 5 to 16 bh up.** 11 of the 13 were on the same stretch of steep rock.
- **Over the 16 counted matches (§7), 14 of the 141 throws never slid at all.**
- **Combat would leave it.** Being thrown into a cliff and bouncing off is what should happen there.

## 7. How often it lands

**This is a script, not a person.** It starts the hold at every chance, against the computer on Medium, on World's full stack. It's the most anyone could get. Game Design's bar was one try in three, and no more than 3 throws a minute.

| | Matches | Tries that threw him | Throws a minute |
| :--- | ---: | ---: | ---: |
| **Tier 3, 1 bh: the first copy** | 16 | 141 of 338, **42%** | **2.43** |
| Tier 3, 2 bh | 16 | 188 of 447, 42% | 3.23 |
| Tier 4, 2 bh | 8 | 42 of 116, 36% | 1.43 |

- **Tier 4 wasn't counted at 1 bh.** 14 of its 42 throws came only from the higher limit, so expect about 1 a minute.
- **2 bh didn't make a try likelier to land.** It only made more tries. It's over the line, though not by a clear margin: the rates are good to about 0.3 a minute, and 2 bh gave more throws in 9 of the 16 pairs.
- **What stopped the 197 other tries at 1 bh:** 65 full holds went across, 47 were broken by a blow, 33 were out of reach, and 27 were guarded. The rest were taken by the game, dodged or lost.

**The number that would bring 2 back:** full holds that went across with him 1 to 2 bh up. At 1 bh that was **30 in 16 matches, about 2 a match** (0 to 5), or 14% of the 207 holds that sent him.

- **Some of those 30 were over the sea,** where he goes across at any height. The logs don't say how many. In four matches replayed at 2 bh, every hold that went across from under the limit was over the sea.
- **So a count from Orb's recording should leave out the sea,** as it leaves out flying and buildings.
- **A person will see more of these than the script,** because it waits for him to come under 1 bh and nobody can judge that by eye.

Logs: `runs/the-throw/2026-12-22-count-full-stack.txt` and `2026-12-22-lengths-full-stack.txt`.

## 8. The first throw of a match, on all 12 planets

**On the version Orb gets, 22 December 2026:** 96 throws from World's baked starts, both ways, tiers 1 to 4, on a rival who stands still.

**As the game starts, most first throws fail: 16 of 96 go as they should.** Both fighters stand in the crater they made as they landed. The thrown body rides up its side, and a crater's lip throws a slide into the air on purpose (`leave.rimLift` 3 in `contact.json`). 74 of the 96 go over 5 bh up, 65 at the most, and 73 leave no trench. The throw, trench, slide-out and starts checks all start a match with `"intro": false`, which digs no craters, so none of them could show it. A match over the network starts that way too, and isn't affected.

| | Go as they should | Over 5 bh up | No trench |
| :--- | ---: | ---: | ---: |
| As the game starts | 16 of 96 | 74 | 73 |
| **No entrance craters:** `craterEnergy` 0 in `data/fight/intro.json` (1.5 today) | **82 of 96** | 1 | 4 |
| Craters kept, their lips no longer throwing a slide: `rimLift` 1 | 60 of 96 | 15 | 25 |

- **The craters are there on purpose:** they are part of the crater-landing entrance (`docs/design/rule-of-cool.md`, row 7), and `craterEnergy` 0 takes them out of the picture as well.
- **"As they should"** means a trench at least a third as long as the slide, and no stop over 900 u/s.
- **With no craters, every number is the same as from flat ground.** Smaller craters (`craterEnergy` 0.5 and 0.15, planet 7) still throw them up.
- **The rival never moves here.** A real one may have left their crater by the first throw. On planet 7, with the rival 3 or 6 bh further from the thrower's start, toward is clean. The other way still crosses a crater and goes up.
- **With no craters, the way the start is laid for:** 42 of 44 on the 11 planets that have a start. The middle slide is 18, 29, 42 and 62 bh at tiers 1 to 4, and the middle trench 10, 20, 31 and 51.

**Planets to look at, with no craters:**
- **Planet 3** has no start. Toward goes straight into a 47° slope, and three of the four fail.
- **Planet 9, toward, tiers 3 and 4:** they leave the ground early, and the trench is 3 and 14 bh long.
- **The other way,** at tier 4 on planets 2, 5, 6, 7 and 11, at tier 3 on 2 and 11, and at tier 2 on 7: they leave the ground and the trench is short. Planets 6, 7 and 11 only promise one way.
- **Planet 12, the other way, tier 4:** a good 53 bh trench, then a dead stop on a wall of ground at 1,316 u/s after 60 bh.

**The ring turns during many throws:** by 5° or more in 41 of the 96 slides, up to 24°. The cause is always the brawl's own turn, which starts before the send and carries on under the slide. It never happens at tier 1. The hold turns it too, by 4 to 11° in 38 of the 48 throws at tiers 3 and 4, so the body doesn't go down quite the line World picked.

Logs: `runs/the-throw/2026-12-22-first-throw-12-planets.txt`, made with `first_throw.gd`.

## 9. Throws late in a fight, and what crosses a crater

**22 December 2026, on the version Orb gets, before World's cure.** Two Medium computers fought on each of the 12 planets, from an entrance that dug no craters. After 60 and 120 seconds both stopped, and the first threw the second toward, from where the fight had left them, both ways, at tiers 2 to 4. The fight was put back after each throw. That is 114 throws from 19 places; at 5 more moments the rival was over water.

| | Throws | Cross a crater | Of those, over 5 bh up | Cross none | Of those, over 5 bh up |
| :--- | ---: | ---: | ---: | ---: | ---: |
| After 60 s | 60 | 24 | 11 | 36 | 0 |
| After 120 s | 54 | 39 | 19 | 15 | 0 |
| **All** | **114** | **63** | **30** | **51** | **0** |

- **Every throw that went high had crossed a crater.** The highest was 99 bh. By tier, 7, 10 and 13 went over 5 bh up at tiers 2, 3 and 4, of 38 each. (Corrected the same evening: the first count had 29. It started at the first slide, so it missed one that bounced up as it landed.)
- **By place:** a throw went high at 4 of 10 places after 60 s, and at 7 of 9 after 120 s.
- **As they should (section 8's measure):** 17 of the 63 that crossed a crater, 42 of the 51 that didn't.
- **Most of it is the lip rule** (`leave.rimLift` 3). The same throws from the same places with it at 1: 9 of 63 over 5 bh up, 23 bh at most, 33 good.
- These fights were at tier 1 or 2, so their craters are the small ones. Later in a match they are bigger.

**Two things about the lip rule, for World:**
- **It reads craters by strip x, and nothing moves that x when the ring turns.** Each one is exact when dug. After 120 s of a fight on planets 7, 10 and 12 they are up to 17 of their own radii to the side of the line and 11 along it, and the rule still counts them as on it (`crater_places.gd`, `2026-12-22-crater-places.txt`). In 22 of the 114 throws it held for at least a tick where there is no lip, and one of them clearly went up there (planet 12, tier 2, 5.1 bh). In 14 it missed a real lip.
- **It triples ordinary uphill ground beside any crater, however shallow.** An entrance dish 600 units across the radius and 6 deep still gives only 69 of 96 good first throws, against 82 with no craters.

**The shallow dish, dropped on the EP's word:** with the lip rule as it is, no dish reached 80 of 96; the best was 70 (900 across the radius, 20 deep). With the entrance's craters off the lip rule's list, 80 of 96 are good at 600 by 43, today's depth and three times as wide, and also at 400 by 20. `first_throw.gd --dish` needs one scratch line in `sim/core/intro.gd` (a static `dishShape`, passed to `WorldCrater.dig`).

**Orb asked for flights off a crater's lip** (`docs/design/balance-targets.md` section 20: "A fighter who skids up a crater's side should fly off the lip"). A cure for the throw shouldn't take that away from every other knock.

**To run it again on another version** (a scratch clone set to Orb's state; copy both probes into its `sim/director/tools/`):
1. `first_throw.gd`, all 96, the entrance as the game leaves it.
2. `late_throw.gd`, the whole fight on that version: compare the shares.
3. `late_throw.gd --arms=game,try --try=<script>:<static>=<value>`, if the cure has a switch: the same places, throw against throw.
4. `python late_read.py <logs> --before <the before logs>`.

Before: `runs/the-throw/2026-12-22-first-throws-before.txt` and `2026-12-22-late-throws-before.txt`.

## 10. World's cure, on and off

**22 December 2026, `proof/throw` a5af24179 in Orb's state.** A player's thrown body now plows through a crater's side (`plow` in `data/biomes/trench.json`; [trench.md](../world/trench.md)). Every throw was made twice from the same tick, with the cure and without it (`--arms=game,try --try=res://sim/world/contact.gd:PLOW=false`).

**First throws, 96, the entrance as the game leaves it:**

| | Good | Over 5 bh up | No trench |
| :--- | ---: | ---: | ---: |
| Cure off | 12 | 82 | 77 |
| **Cure on** | **92** | **0** (3.6 at most) | **0** |

- By tier, 23, 24, 23 and 22 of 24 are good. The middle slide is 17, 27, 42 and 60 bh, the middle trench 9, 18, 31 and 49.
- The four that aren't good: three short trenches (planet 2 toward at tier 1 and the other way at tier 3, planet 6 the other way at tier 4) and planet 12 the other way at tier 4, a 52 bh trench and then a wall of ground at 1,347 u/s.
- Off is 12 here and 16 in section 8, because planets 3 and 9 have new starts.

**Late in a fight, 108 throws from 18 places:**

| | Throws | Good, off | Good, on | Over 5 bh up, off | Over 5 bh up, on |
| :--- | ---: | ---: | ---: | ---: | ---: |
| A crater in the way | 65 | 16 | **53** | 40 | **7** |
| None | 43 | 35 | 35 | 0 | 0 |

- **37 throws got better, none got worse.**
- With the cure off, every throw on the ten planets whose start didn't change is the same, number for number, as in sections 8 and 9: 80 of 80 first and 90 of 90 late. The whole run was made twice, with the same result.

**The seven that still go over 5 bh up.** The height is over the ground beneath them, so ground that falls away counts:

| Planet, time, way, tier | Up | Over the spot they left | Why |
| :--- | ---: | ---: | :--- |
| 1, 120 s, toward, 4 | 21.7 | 25.6 | **Bounces as it lands**, on a hole's steep side dug into a 22° hill with old trenches in it. With the cure off it does the same (23.0) |
| 1, 120 s, toward, 3 | 10.6 | 13.2 | The same place |
| 1, 120 s, back, 4 | 9.2 | 5.6 | Off a natural cliff 24 bh on, and a bounce. No crater there. A good throw |
| 11, 120 s, toward, 4 | 9.5 | 1.5 | A hole too deep for a trench in sand: out and on, not up, as ruled. The ground falls away at 30°. A good throw |
| 3, 60 s, back, 4 | 6.3 | 1.5 | A natural crest 14 bh on |
| 9, 120 s, back, 4 | 5.4 | 0.2 | Off a bank into the sea |
| 9, 120 s, back, 2 | 5.1 | 1.0 | The same bank |

Only planet 1's two are a body thrown up by a crater. They start as a bounce in `_land`, before the plowing starts.

**The other seven with a crater in the way that aren't good:** three stop dead on a wall at 1,762 to 2,244 u/s, against one with the cure off (planets 1, 2 and 3, toward, tier 2: a hole deeper than the table with a steep side, so a crash as ruled), three are downhill or over natural bumps with a short trench, and one goes into the sea.

**Two things to look at on screen, both new with the cure:**
- **A tumbling body goes under the ground and nothing opens over it.** The line under the ground holds for a tumble as well, but only a skid cuts the trench. The body passes under the crater's loose rim and the rim stays. On planet 1 after 120 s, toward, tier 4, it tumbles more than a quarter of a body under for 43 ticks (0.7 s). It happens in 5 of the 65 late throws that cross a crater, three of them good throws, and in 1 of the 96 first throws (planet 3, back, tier 1, 5 ticks).
- **The landing's freeze holds the body in the ground.** In 35 of the 48 first throws at tiers 3 and 4, the frozen ticks of the hit show them more than half a body under the ground as drawn, because the trench only opens behind them. Moving, they are under by one body at most in the first throws, and 1.9 late in a fight (planet 3, toward, tier 4, 6 ticks).

Logs: `runs/the-throw/2026-12-22-first-throws-plow.txt` and `2026-12-22-late-throws-plow.txt`. `late_read.py --list` names every throw that isn't good.

## 11. The trench to the body, on and off

**22 December 2026, `proof/throw` 8ca7b932d with World's patch `trench-to-the-body` (sha1 dda3eb1d), in Orb's state.** The 96 first throws, each made twice from the same tick, with the new end and without it (`thrown.enabled` in `data/biomes/trench.json`). World's crater cure is on in both. The run was made four times with the same throws every time.

**The throw is the same.** Length, height and stop are equal in 96 of 96.

**How deep the trench is 3 bh before the body.** Nine of the 96 are in the air there and aren't counted. Depths are under the ground around the trench. "Limit" is the 26 December copy's lower limit (none at tier 1).

| | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| The end size on rock and soil, bh | 0.5 | 0.7 | 0.9 | 1.2 |
| Throws counted | 24 | 20 | 23 | 20 |
| Off: middle, bh | 0.15 | 0.00 | 0.08 | 0.18 |
| Off: under the limit | - | 20 | 23 | 20 |
| **On, along the line as it is when they stop:** middle, bh | 0.50 | 0.70 | 0.90 | 1.20 |
| the worst, as a share of the end size on its ground | 1.00 | 0.99 | 0.99 | 0.97 |
| under the limit | - | 0 | 0 | 0 |
| **On, where the body really went:** middle, bh | 0.50 | 0.10 | 0.45 | 1.20 |
| the worst, as a share of the end size on its ground | 0.96 | 0.00 | 0.00 | 0.00 |
| under the limit | - | 13 | 10 | 3 |

**The two "on" readings differ because the ring turns under the slide** (section 8). The new end is cut 3 bh behind the body, on the line as it is at that moment. If the line has turned since the body passed, the cut lies beside the body's track.

- **The line holds still in 50 throws,** all 24 at tier 1 among them. There the trench lies where the body went, at full depth.
- **It turns in 46:** 20 at tier 2, 13 at tier 3 and 13 at tier 4. The cut is beside the track by 2.4, 2.9 and 3.6 bh at its widest in the middle throw, 6.7 at most (planet 12, back, tier 3). In 31 of these throws the body crossed ground with less than a fifth of the end size.
- **The trench bends, it doesn't break.** No throw has undug ground between one piece and the next, except across a long hop. From 3 bh before the body back, about 2 bh of trench lies on the final line at tiers 2 and 3 and 5.5 at tier 4, before it bends off.

**Decided (the Executive Producer, the same evening): the line stops turning.** From the release of a player's throw until the thrown body stops, the ring eases to rest and no new turn starts. Encounter builds it. The trench keeps being cut on the line, and "where the body really went" is the pass line from here on.

**By ground,** along the line at the stop, the worst is 0.97 of that ground's own end size: crust (1 throw), frost (4), rock (13), sand (13), snow (38), soil (8), turf (10). None was on ice, paving, rubble, ash or shingle.

**Bare ground and trench under the air,** in the 50 throws whose line holds still:
- **Bare: 3 throws,** all in the last 1.2 bh before a long hop (planet 2 back tiers 3 and 4, planet 3 back tier 4). That's the slope up to the take-off, which isn't dug yet (below).
- **Under the air: 3 throws,** for 1.0 to 1.4 bh just before the landing after a long hop (planet 2 toward tier 1, and back tiers 3 and 4). Without the new end it's 3.4 to 4.4 bh. The bar was half a body height.
- **A hop of 1 bh or less is run straight through.** 13 throws have only such hops, but 12 of them are on a line that turns, so this list hardly tests them.

**Hops.** 20 throws leave the ground after the first touch, 7 of them for more than 1 bh along it. Of the nine in the air 3 bh before the body, five have the full depth there and four have none, all four after a hop of more than 1 bh.

**Not comparable with section 10:** the trench's length. The new end is cut over the old trench, so the sum of the pieces is longer than the slide. By the measure of "good" here, 94 of 96 are (92 without). Planets 6 and 8 have new start spots since section 10; the other 80 throws are the same as there.

**The slope up to the body isn't dug in this version** (World's finding, being mended). Its pieces are 28 units long, and a piece shorter than a ground column (32) is skipped. Along the line at the stop, the trench is at 0.74, 0.21 and 0.00 of the end size at 2.25, 1.5 and 0.75 bh before the body, where an even slope has 0.75, 0.50 and 0.25 (the late throws below, middle). A body that comes down from a hop and lies still often leaves no mark: 5 of the 21 late throws that came down again.

Log: `runs/the-throw/2026-12-22-first-throws-to-the-body.txt`, read with `late_read.py`.

### When the thrower chases at once

**The 96 first throws again, on the same version, before Encounter's change,** with the thrower doing two things from the release on:

| The thrower | Caught mid-slide | The ring turns under the slide | At the pass line |
| :--- | ---: | ---: | ---: |
| Stands still (above) | 0 | 46 of 96, 24° at most | 56 of 87 |
| **Flies after them** (stick and sprint) | 0 | 46 of 96, 24° at most | 55 of 89 |
| **Taps X** (the chase) | **96 of 96** | **82 of 96**, 27° at most | 90 of 91 |

- **Flying after them changes nothing about the ring.** The turn is the brawl's own, as with a thrower who stands still.
- **Tapping X turns the ring by itself.** The chase asks for a turn of its own in 36 throws, up to 27°, and the brawl's turn runs in 46. All 48 throws at tiers 1 and 2 turn.
- **The chase always catches the body before it stops,** 11, 18, 30 and 44 bh along in the middle throw at tiers 1 to 4, and sends it on. So a rule that lasts "until the thrown body stops" has to say what a catch does.
- **The trench is fine there,** because the body is caught at speed, while the skid still cuts right under it. The one that isn't, planet 11 back tier 4, was caught in its last roll: 0.41 of 1.2 bh.

### Late in a fight

**108 throws from 18 places, the new end on and off.** These had never been run with it.

- **At the pass line: 88 of 95 with it, 14 without.** Eight more are in the air 3 bh before the stop, and five slid too short to read.
- **The seven that miss are the seven where the ring turned,** and no others: planet 7 toward tier 2, planet 2 back tier 2, planet 3 back tier 2, planet 12 back tiers 2, 3 and 4 (all after 60 s), and planet 3 back tier 2 after 120 s.
- **The throw is the same in 107 of 108.** Planet 8, 60 s, toward, tier 3 slides 8.7 bh instead of 8.6 and ends at 316 u/s instead of 308.
- **None got worse.** Good throws are 97 with it and 89 without; 8 go over 5 bh up either way.
- Old trenches and craters count in these depths, so compare the two columns and not one alone.

Logs: `runs/the-throw/2026-12-22-chased-throws-before.txt` and `2026-12-22-late-throws-to-the-body.txt`. The trench is read by `trench_read.gd`, which both probes use.

### The last run

On World's new cut and Encounter's change together: the 96 with the new end on and off, the 192 chased throws, and the 108 late ones. Passing is:
- where the body went, 0.9 of the end size or more 3 bh before the stop, in every throw that isn't in the air there;
- the slope up to the body at least half of an even one at all three spots;
- the ring turning less than 1° under the slide: from the first touch, or from 10 ticks after the release if that's later (its ease), until the stop or the catch, which ends the hold. Game Design's own row asks for 0° from those 10 ticks on ([game-design.md](../world/ring-any-angle/game-design.md) section 17), so both are read;
- a mark wherever a body comes down and lies;
- the throw itself unchanged, on against off.
