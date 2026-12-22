# The throw: getting a body along the ground, on purpose

Combat, 22 December 2026, for the first milestone in `docs/ep/week-plan-2026-12-22.md`. Beside `blows-on-ground.md`. It comes from reading the code on main and from arithmetic (`runs/blows-on-ground/throw_table.py`). **§6 is what was run:** 54 throws on main. 1 bh is a body height. The poses are Animation's.

## 1. In short

1. **One press gives this throw today, and only at tiers 1 and 2:** hold the right stick **down** to its top stage beside a rival who's standing. From tier 3 the same press often slams him straight down instead.
2. **The press you'd expect, right stick *toward*, sends him through the air.** At tier 3 he lands with about an eighth of the force he left with, and at tier 4 a tenth.
3. **Smallest fix: one rule.** Held to the top toward a rival who's *standing*, the right stick throws him along the ground, at every tier (§5).
4. **Best throw: 20° to the ground, at full power,** onto ground no steeper than 10° for 45 bh. At tier 3 that's a trench about 40 long on level rock (on paper; the first real ones, on uneven ground, ran 23 to 32), 5 bh wide and 1.6 deep where he touches, narrowing to 3 by 0.9 (§3), and the slide lasts 1.7 seconds.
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

**Full power, thrown at 25° (today's angle) on level ground.** At 20° it runs about 6% longer. Width and depth are Game Design's, with World's rule that no side reaches 45°. **They are the size where he touches,** the biggest the trench gets, not an average.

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
| **Rock:** where he touched | 2.6 x 0.8 | 3.6 x 1.1 | **5.1 x 1.6** | 7.1 x 2.2 |
| where the trench ends | 1.9 x 0.5 | 2.3 x 0.7 | **3.0 x 0.9** | 4.0 x 1.2 |
| **Soil:** where he touched | 3.1 x 0.8 | 3.8 x 1.1 | 5.1 x 1.6 | 7.1 x 2.2 |
| where the trench ends | 2.4 x 0.5 | 2.8 x 0.7 | 3.4 x 0.9 | 4.1 x 1.2 |

- **It opens with a scoop twice as wide,** for the first trench's width of the way, and no deeper.
- **The last 4 bh on rock, 3 on soil, are only a thin furrow,** because he's rolling by then. The heap lies past that.
- **Nothing in the throw needs one constant size.** Length and time come from his speed, the ground's grip and the slope. The floor rises about 1° along the way, so it can't stop or lift anyone.
- **The heap he stops against** is half as high as the trench is deep where he touched (ruled 22 December): 0.4, 0.6, 0.8 and 1.1 bh at tiers 1 to 4.

**Half power** gives nearly the length and depth of the tier below at full power.

**The slope matters most on a range,** because the throw is aimed from level, not from the ground (tier 3, rock, thrown at 25°):

| The ground ahead | Angle he meets it at | What happens |
| :--- | ---: | :--- |
| 20° downhill | 5° | A 50 bh skid, if nothing sends him off a crest |
| 10° downhill | 15° | A 45 bh skid |
| Level | 25° | A 39 bh skid |
| 10° uphill | 35° | A 33 bh skid |
| **15° uphill or steeper** | **40° or more** | **A bounce, and no long trench** |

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

## 5. What's missing, in the smallest form

| | What | Size | Whose |
| :--- | :--- | :--- | :--- |
| **1** | **Right stick toward, held to the top, on a rival standing within 1 bh of the ground: throw him along it.** The game already has the drive. This press only has to ask for the "down" kind of send while still aiming toward, and the slam and the flights drop out | One line in `stick.gd` `_fullSend`, one switch in `stick.json` `fullSend`, off | Encounter |
| **2** | **Aim it from the ground, not from level:** 20° to the slope he's standing on | A few lines in `launch.gd` `driveDir`, for this throw only | Encounter |
| **3** | **A start that faces 45 bh of ground under 10°** | A rule for the range start | World, Game Design |

- **1 is the only one the milestone can't do without.** If 3 is in, 2 can wait.
- **What it costs:** toward no longer sends a *standing* rival across. A rival in the air still goes across, and B still does it too. Buildings can lose some hits this way, so Game Design should say yes first.
- **The skid itself needs World's trench fix first.** Until then a body can still ride its own trench and stop somewhere else.

## 6. To check when the PC is free

`runs/the-throw/throw_probe.gd` does rows 1 to 3 with a real hold of the stick. With World's trench on, it also reads both ends of the trench.

**What was run:** 22 December, main, World's trench off, every throw the first send of its match. Six open spots on one planet, both facings, rival standing, the stick held to the top. I asked for ten spots, but only six had 45 bh clear of buildings, water and steep ground.

**Right stick down: along the ground, 24 of 24.** No bounce at the touch, meeting the ground at 19° to 40°.

| | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| Force where he touched | 6.4 | 12.4 | 24.2 | 47.2 |
| Length, bh: shortest to longest, average | 6 to 11, **8** | 14 to 19, **17** | 23 to 32, **26** | 38 to 51, **45** |
| On paper, level soil (§3) | 13 | 21 | 33 | 52 |

**Where the missing length goes** (tier 3, average of the six; the last row but one is the same six throws with no trench dug):

| | Length, bh | It costs |
| :--- | ---: | ---: |
| On paper | 33.2 | |
| At the angle he really met the ground, on that ground's grip | 32.1 | 1.1 |
| Along the real slope, never leaving it | 32.1 | **0** |
| With the ground's own bumps | 28.3 | **3.8** |
| With today's trench as well | 26.4 | **1.9** |

- **Bumps cost the most, and they come from single crests, not from rough ground.** Three of the six spots had a crest that threw him into the air, at a cost of 2 to 13 bh each. On the other three, with no trench, he came within 0.6 bh of the sum. So the braking on paper is right.
- **The worst is a crest met at full speed.** At tier 4 one hop of 15 bh cost him 40% of his speed and 19 bh of length.
- **Today's trench kicks him up near the end.** Once he's under about 1,500 units a second he hops off it, usually twice, and each landing costs speed. That happened in 21 of 24 throws, and in none of the six with no trench (tier 3 only). It's probably why tier 1 loses a third of its length, but tier 1 wasn't run without a trench. World's mended trench should end this, and the probe will show it.
- **For the start on the range:** no crest in the first 45 bh matters more than how steep it is.
- **For QA's TH-1:** compare with the probe's "along this ground" length, not with the table. Without the trench, five of the six pass at 80% of it. The sixth is the full-speed crest.

**Right stick toward, today: along the ground 6 times of 24,** always as TREE LINE, a flat send the planner offers near trees. Those six slid 14, 24, 33 to 35, and 59 to 72 bh at tiers 1 to 4.

| What toward gave | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: |
| Along the ground (TREE LINE) | 1 | 1 | 2 | 2 |
| Through the air (SMASH ACROSS, DOWNHILL) | 5 | 3 | 3 | 2 |
| BUILDING SMASH | 0 | 2 | 1 | 2 |

- **BUILDING SMASH came up in 5 of 24, with no building inside 45 bh.** The planner looks further than that. With Game Design's exception, those five would still go at the building and not along the ground. So "no building ahead" in QA's rows has to mean that the planner offers none.

**Still to check:**

1. The same press later in a match, at tiers 3 and 4, once the straight slam is due (§2).
2. With rule 1 on: ten out of ten give the drive, at every tier.
3. On the range: the length, whether he bounced, and whether he left the ground on a crest.
4. **How often a player lands a full hold on a standing rival.** Nobody has counted, and it decides whether this is a moment or a rarity.
