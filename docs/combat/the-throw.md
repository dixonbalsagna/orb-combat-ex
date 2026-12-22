# The throw: getting a body along the ground, on purpose

Combat, 22 December 2026, for the first milestone in `docs/ep/week-plan-2026-12-22.md`. Beside `blows-on-ground.md`. It comes from reading the code on main and from arithmetic (`runs/blows-on-ground/throw_table.py`). **Only the six throws in §6 were run.** 1 bh is a body height. The poses are Animation's.

## 1. In short

1. **One press gives this throw today, and only at tiers 1 and 2:** hold the right stick **down** to its top stage beside a rival who's standing. From tier 3 the same press often slams him straight down instead.
2. **The press you'd expect, right stick *toward*, sends him through the air.** At tier 3 he lands with about an eighth of the force he left with, and at tier 4 a tenth.
3. **Smallest fix: one rule.** Held to the top toward a rival who's *standing*, the right stick throws him along the ground, at every tier (§5).
4. **Best throw: 20° to the ground, at full power,** onto ground no steeper than 10° for 45 bh. At tier 3 that's a trench about 40 long on rock, 5 bh wide and 1.6 deep where he touches, narrowing to 3 by 0.9 (§3), and the slide lasts 1.7 seconds.
5. **The thrown fighter can do nothing** from the release until he gets up. Fine for the milestone, not for later (§4).

## 2. What each press does today

**It's the same for all four fighters.** With the energy model on, a send's strength comes only from tier and power, and no kit has its own numbers for these presses.

| Press, rival standing beside you | What he does | A trench? |
| :--- | :--- | :--- |
| **Right stick down, held to the top** | Tiers 1 and 2: driven forward and down at 25°. Tiers 3 and 4: slammed straight down whenever that slam is due (once every 30 s for each fighter), otherwise the same drive | **Yes,** except when it slams |
| **Right stick toward, held to the top** | Sent across, through the air. Near mountains the game may pick a nearly flat send instead, which does cut a long trench | Seldom |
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
- **Art's picture** ([rock-kinds.md](../art/rock-kinds.md)) has the same shape, half again deeper: 6.8 x 2.4 to 3.6 x 1.1. It took this table's size as the average. At 2.4 deep, World's 45° rule needs 7.8 wide, not 6.8. Going that deep is Game Design's call, and four numbers in World's `trench.json`.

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

**First six throws** (22 December, main, World's trench off): right stick down held to the top, tier 3, six open spots, both facings, rival standing.

| | Measured | On paper |
| :--- | ---: | ---: |
| Sent along the ground | 6 of 6 | All, until the slam is due: these were each match's first send |
| Force where he touched | 24.2 | 24.1 |
| Bounced at the touch | 0 of 6, at 20° to 39° to the ground | 0 under 40° |
| Length, bh | **23 to 32, middle 26** | 33 on level soil |

**The skids run about a fifth short of the table.** The table's ground is level and smooth. Here it sloped up to 14°, and every skid left the ground once or twice on a bump. Which of the two costs more isn't measured, nor is what today's old trench does to it. QA's row TH-1 asks for 80% of my length, and four of these six fall short of that. Run it on World's mended trench before moving either number.

1. Tiers 1 to 4, rival standing, each full hold ten times: which send comes out. My table is from reading, not from play.
2. With rule 1 on: ten out of ten give the drive, at every tier.
3. On the range: the length, whether he bounced, and whether he left the ground on a crest.
4. **How often a player lands a full hold on a standing rival.** Nobody has counted, and it decides whether this is a moment or a rarity.
