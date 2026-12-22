# What every blow does when it reaches the ground

Combat, 21 December 2026, for Game Design's `docs/design/ground-that-breaks.md` and Simulation's `docs/architecture/broken-ground-contract.md`. Stream 10 of `docs/ep/proposals/planet-and-ground.md`.

**Nothing here was run.** It comes from reading the code on main and from arithmetic (`runs/blows-on-ground/ground_table.py`, which reads the real data files). 1 bh is a body height. **Force** is Game Design's scale: (landing speed ÷ 900)². Tiers are at half power. *First value* means mine, to judge in the toy.

## 1. In short

1. **Five kinds of touch, five marks.** Feet crack, a dropped body makes a bowl, a thrown body cuts a trench, a beam cuts a line, a shot pocks (§2).
2. **Size the mark by the force it lands with, not the force it left with.** For a smash along the ground they're very different: at tier 4 it leaves at 24 to 47 and lands at 3 to 5 (§3).
3. **Most throws make trenches, not bowls.** Only a landing steeper than 70° makes a bowl. The trench is the mark to get right first.
4. **Three answers for Game Design** are in §5: yes to the slam and spike, with two additions; yes to the bounces, read as heights; and what a beam and a shot do at a crater's edge.
5. **Four faults in today's marks** are in §6. The biggest: any beam aimed about 15° or more below level digs a round crater up to 32 bh in radius, whatever the tier.

## 2. What touches the ground, and how

Force lands at tiers 1, 2, 3, 4. "Digs" is on soil.

| What | Arrives | What touches (*first values*) | Kind | Force | Digs? |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Light blow** near the ground | Along its own line | A fist or foot, 0.15 bh | One hit | 0.1, 0.3, 0.5, 1.0 | Never: paint and dust |
| **Medium blow** | Along its line | The same | One hit | 0.3, 0.6, 1.3, 2.5 | Never |
| **Stomp, or a tapped heavy into the ground** | Straight down | **Two feet,** 0.3 bh | One hit | 0.8, 1.5, 3.0, 5.9 | Never: a star of cracks from the feet |
| **Slam or spike** on a body in the air (plain) | Straight down | **A back and shoulders,** 1 bh across | One hit | 0.8, 1.5, 3.0, 5.9 (§5.1) | A small bowl |
| **Grab's slam or throw** | A slam straight down; a throw as a thrown body | The same | One hit; a throw, one hit then a drag | 1.6, 3.1, 6.0, 12 | Bowl or trench, by its angle |
| **Launch,** half share | §3, by direction | **A whole body lying along its way,** 1 bh long, 0.4 wide | One hit, then a **drag** if under 70° | §3 | Bowl or trench |
| **Full-power hit, or a level-3 charge** | §3 | The same | The same | §3 | Bowl or trench |
| **Knock-back on the feet,** tier 1 | Level | Two feet | A **drag,** 3.5 bh | 1.1 | Nothing today |
| **Knock-back on the feet,** tiers 2 to 4 | Level | Two feet | A **drag,** 5, 6.5, 8 bh | 1.5, 1.9, 2.6 | A trench today, too deep (§6) |
| **Beam** | Along its line, any angle, with up to 15° of help onto the rival | **Its width:** 1.2, 1.9, 2.5, 3.2, 3.9, 4.5 bh at stages 1 to 6. A fighter's top stage grows with tier, from 2 to 6 | A **line** | By stage: a quarter, half or all of a full hit's | A long cut (§6) |
| **Bolt** | Along its line | 0.4 bh | One hit | 0.1, 0.2, 0.2, 0.3 | A pock on main; nothing in Orb's copy |
| **Charged shot** | Nearly level, dropping a little | 0.8 bh | One hit | 0.8, 1.0, 1.4, 1.8 on main | 1.9 to 2.8 bh in radius; 2 to 3 in Orb's copy |
| **Heavy clash,** both blows meeting | Straight down from the meeting point | A shockwave, no body | One hit | 1.7, 2.6, 3.5, 4.4 | A round dish (§6) |
| **Two beams bursting** near the ground | From the burst | A blast | One hit | 18, 43, 76, 115 | A wide bowl, 9 to 23 bh in radius |
| **Powering up** on the ground | Straight down | Feet, then a ring | One hit | 1, 9, 34, 84 | As Game Design's table |
| **Entrance landing** | Straight down | Feet | One hit | 1.5 | 2.6 x 0.6 |
| **A fighter landing under control** | Any | Feet | One hit | None | Never |

- **The stomp is only a pose today.** Two fighters have it as the blow that launches a body downward. The body then makes the mark, and the foot leaves none. The force above is what I'd give the foot.
- **On a downed rival a stomp goes to the torso or limbs only,** never the head, neck or groin (RL-134).
- **The meteor** keeps its own numbers.

## 3. A thrown body: how hard and how steep it really lands

Flat ground. "Left" is the force the blow gave it. The rest is at touchdown.

| Direction | Share | | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | :--- | :--- | ---: | ---: | ---: | ---: |
| | Launch | **Left** | 3.2 | 6.2 | 12 | 24 |
| | Full | **Left** | 6.3 | 12 | 24 | 47 |
| **Driven down,** from 2 bh up | Launch | Lands | 3.0 at 34° | 5.7 at 31° | 11 at 29° | 22 at 27° |
| | Full | Lands | 5.9 at 31° | 12 at 29° | 23 at 27° | 45 at 26° |
| **Driven down,** from 12 bh up | Launch | Lands | 4.8 at 69° | 7.3 at 63° | 13 at 59° | 23 at 56° |
| | Full | Lands | 7.5 at 63° | 13 at 59° | 24 at 56° | 45 at 54° |
| **Crater slam** | Launch | Lands | 3.8 at 82° | 6.7 | 13 | 24 |
| | Full | Lands | 6.9 at 82° | 13 | 25 | 48 |
| **Smashed across,** from the ground | Launch | Lands | **1.2** at 30° | **1.7** at 36° | **2.2** at 45° | **3.1** at 58° |
| | Full | Lands | **1.7** at 36° | **2.3** at 46° | **3.1** at 58° | **4.9** at 72° |
| **Sent up,** then falling | Launch | Lands | 3.0 at 88° | 5.8 | 11 | 22 |
| | Full | Lands | 6.0 at 89° | 12 | 23 | 44 |

**What a landing turns into today:**

| Angle to the ground | Tiers 1 and 2 | Tiers 3 and 4 |
| :--- | :--- | :--- |
| 70° or more | **Bowl** | **Bowl** |
| 40° to 70° | **Trench** | One bounce, then a trench |
| Under 40° | **Trench** | **Trench** |

**Trenches on soil today, driven down from 2 bh** (width x depth, then length, bh):

| | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | :--- | :--- | :--- | :--- |
| Launch | 2.6 x 1.0, 6 long | 3.0 x 1.6, 10 | 3.6 x 2.0, 18 | 4.5 x 2.0, 29 |
| Full | 3.0 x 1.4, 11 long | 3.7 x 2.0, 18 | 4.5 x 2.0, 30 | 5.8 x 2.0, 48 |

- **Why "across" lands so soft:** a flying body loses almost half its sideways speed every second. A tier-4 smash is in the air for nearly four seconds. That's right for the flight, but its mark hardly grows with tier. Its growth shows in the **buildings** it goes through on the way. Don't size it from what it left with.
- **Depth stops growing at 2 bh.** From tier 2 up, a full trench gets longer and wider but not deeper.

## 4. Two rules I'd add

1. **Split a slanted landing instead of switching.** Today a tier-1 launch landing at 69° cuts a scrape 2 bh long, and at 71° it digs a bowl nearly 5 bh in radius. Let the part of the force going **into** the ground dig a bowl, and the part going **along** it cut the trench: force x sin² and force x cos². So a 30° landing is a quarter bowl and three quarters trench, and every thrown body leaves a long mark with a bowl where it struck. No new numbers.
2. **What the ground takes, the body loses.** Ground that opens under a body has used up its force, so that body shouldn't also bounce (§5.2).

## 5. Game Design's three answers

### 5.1 The slam and the spike: agreed

Crater from the energy model, falling speed unchanged. Two additions:

| | Share | Force, tiers 1 to 4 | Bowl radius on soil |
| :--- | :--- | :--- | :--- |
| Plain slam (Pile-On), and the down strike | **1/8** | 0.8, 1.5, 3.0, 5.9 | 1.9, 2.7, 3.7, 5.2 bh |
| **Charged to level 1** (missing from Game Design's list) | **1/4** | 1.6, 3.1, 6.0, 12 | 2.7, 3.8, 5.2, 7.3 |
| Level 2 | 1/2 | 3.2, 6.2, 12, 24 | 3.8, 5.3, 7.4, 10.4 |
| Level 3 | 1 | 6.3, 12, 24, 47 | 5.4, 7.5, 10.5, 14.6 |
| **The brawl's spike** | **1/4,** not 1/8 | 1.6, 3.1, 6.0, 12 | 2.7, 3.8, 5.2, 7.3 |

- **Each charge level doubles the force,** so one rule covers all four.
- **Why the spike gets more:** it's the end of a brawl, one in a while. Pile-On can slam once a second. It's also thrown with a launcher, and a launcher's least share is already a quarter (`power.json` `brawl.launchAnywhere`).
- **On bare rock** a plain slam then only cracks it until tier 4, since rock opens at 5. **Agreed on 5.**

### 5.2 The bounce by kind of ground: agreed, as heights

Game Design's numbers work as **how high** the bounce goes. The game multiplies **speed**, so the data needs their square roots:

| Ground | Height (Game Design) | Speed number | In the data today (`ground.json` `absorb`) |
| :--- | ---: | ---: | :--- |
| Rock, paving, ice | 1 | 1 | Rock and paving 1, ice 0.9 |
| Soil | 0.8 | 0.9 | 1 |
| Sand, ash | 0.5 | 0.7 | Desert 0.85 |
| Snow | 0.4 | 0.63 | 0.85 to 0.9 |
| Mud | 0.2 | 0.45 | 0.55 |

- **How high that is on rock:** a tier-3 launch driven down from 12 bh bounces about 3.4 bh up and 18 along, and a tier-4 one 5.8 up and 34 along.
- **Tiers 1 and 2 never bounce off the ground today** (`contact.json` `settle.perTier` is 0, 0, 1, 1). So a fighter would only meet these numbers at tiers 3 and 4, where the ground has opened anyway.
- **What I'd do:** a body bounces only where the ground **didn't open**, at any tier. Then a weak hit bounces off bare rock and a strong one breaks it. That's a change to Orb's "crater or a trench" rule at tiers 1 and 2, so try it in the toy first.

### 5.3 A flat beam or shot at a crater's edge: what happens today

**Which switches do it** (rows in `tools/trial-switches.json`, off on main and on in Orb's copy): the ground stops a beam with **`beam_trial`,** and a shot with **`ballistic_shots`.** Both need to go on in main once Orb is happy. `beam_segments` only adds the stream's bending on top of `beam_trial`.

| | Main | Orb's copy (beam trial, stream and ballistic shots on) |
| :--- | :--- | :--- |
| **Beam at a raised lip** | Goes through. It scorches the ground along its line | Stops where its line enters the ground, lip included. **A held beam lowers the lip by its cut's depth (0.4 to 1.4 bh), then carries on if its line clears what's left,** as it does over nearly every rim |
| **Beam at the far wall, below the untouched ground** | Goes through | **Stops for good** where the wall is deeper than its cut. The wall is burnt, not dug |
| **Behind where it stopped** | | The fighter is safe. **Buildings aren't:** the cut runs on along the same line to the beam's old length |
| **Bolt or charged shot** | A seeking shot flies through the ground to its target | Stops at the first ground on its path. A bolt marks nothing. A charged shot digs a small bowl **downward** where it hit, never sideways into the wall |

**Is a 1.5 bh bowl cover? Yes, from a few steps back.** A standing fighter's hands are half a body up. Against someone in the middle of a bowl 1.5 deep and 6.8 in radius:
- with no rim, the wall is in the way once the shooter is **more than about 3 bh back** from the edge;
- with a rim half a body high, from **anywhere outside** the bowl.
- Closer than that, or from the air, they shoot down into it.

**One thing to decide:** the ground is a height at each point, so no blow can dig sideways. A beam into a wall can cut it down from the top or stop, but never bore a tunnel.

## 6. Four faults in today's marks

| | What happens | What I'd do | Whose |
| :--- | :--- | :--- | :--- |
| **1. A beam digs a round crater** | Any beam aimed about 15° or more below level digs one bowl where it first meets the ground: **7 bh in radius with an empty power bar, 20 at half, 32 at full.** The same for a quick beam and a full one, and at every tier | No bowl from a beam. Its cut is its mark | Encounter (`beam.gd`), World (`crater.gd`) |
| **2. The beam's cut ignores tier** | Its width and depth follow the power bar only: 9 x 0.4 bh empty, 18 x 0.9 at half, 28 x 1.4 full. The sizes in Game Design's table are the design, and nothing reads them yet (`power.json` `beam.halfWidth`, `depthShare`) | Read the energy model | World, Encounter |
| **3. The cut is far wider than the beam** | A full beam is **1.9 bh wide at tier 1 and 4.5 at tier 4,** and cuts 9 to 28. It can't read as a line | *First values:* the cut **a tenth wider than the beam,** so 5 bh at tier 4, and 0.5 to 2 bh deep by tier. The burn keeps the wide size. Judge it in the toy | Game Design, World |
| **4. Sliding feet dig like a body** | From tier 2 a knock-back on the feet cuts a trench **1.0 to 1.6 bh deep** where it starts: as deep as the fighter is tall, or more | Two scuffed lines, 0.1 bh deep | World (`contact.gd`) |

**Smaller:** a heavy clash digs its dish at full size with the fighters as much as 21 bh up. It should fade with height, as a shot's burst already does.

**Faults 1 to 3 have a fix, parked and off:** `docs/combat/pending/beam-line/`.

> **Corrected, 21 December, late.** This page first said a full beam is 2.5 bh wide. That's stage 3 of 6. A top-stage beam is 4.5, so "twice the beam's width" would have cut 9 bh, not 5. Game Design's table (5 bh for a full beam) was built on my wrong number. Its 5 still works at tier 4 as a cut a tenth wider than the beam. At tiers 1 to 3 the same rule gives about 2, 3 and 4.

## 7. What Simulation's record needs from this

- **Force at landing** and **direction** cover every row in §2, with one number for the **kind of touch:** feet, body, beam, shot, blast. Force and direction can't tell a stomp from a slam: both come straight down at the same force.
- **A drag** needs its two ends, the force at each, and the kind of touch.
- **No fifth number for tier.** Force already has it.
