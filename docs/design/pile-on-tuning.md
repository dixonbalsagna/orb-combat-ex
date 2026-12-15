# Pile-On tuning: the feel targets, the numbers that move them, and the first three changes

Owner: Game Design. 2026-12-10. Paper only. Every number is a first value. Made with AI assistance.

**What Orb said after playing single-player Pile-On on 9 December:** Orb loved knocking weak enemies into buildings and craters with heavies. Orb also said "a lot of tuning will be necessary", that the weak enemies "could be a little tougher", and that the camera thrashes between fighters.

**This page sets targets, not values.** Encounter is already working on a first value for toughness: if it meets target 1 below, theirs stands. The camera's framing belongs to Camera. Section 3 covers only the world's swing, which is mine to rule. The rules on `horde-first-size.md` still stand (nobody dies, nothing takes the controller, three at a time). Where this page and that one differ on a number, this page wins.

## 1. Where it stands (the trial's reads on today's data, Medium; `docs/director/horde-trial.md`)

| | Today | What it means |
| :--- | :--- | :--- |
| Toughness | Fodder 1, bruiser and speedster 4 | One light fells a fodder where it stands, so most falls don't fly |
| Twelve fodder, alone | 3.8 to 5.6 s | About 0.4 s each, so a fodder rarely lives long enough to swing (30 ticks of settle after arriving) |
| The run | 7:29 to 7:43 alone, 6:17 to 6:31 with two | In band |
| Body lost | 29 to 35% alone, 21 to 25% each with two | In band |
| A pad that only mashes X | Clears in 4:38, losing 10% | Mashing is the fastest way through. Pushback is too weak |
| Wind-ups a minute | 70 | Busy enough |

## 2. The feel targets

All at Medium, read by QA's Medium pad after a build and checked against Orb's play. *(Amended 2026-12-11: read by QA's **mixed pad** (60% light, 20% medium, 20% heavy), following its kept target; the light-only pad is a reported row. `rulings-2026-12-11.md` §2.)* Targets 4 and 5 are today's rows, kept.

| # | Target | Read as | Numbers that move it | Owner |
| ---: | :--- | :--- | :--- | :--- |
| 1 | **A weak enemy takes a choice to fell.** A fodder survives one light or one medium, and falls to one heavy, a medium and anything, or three lights. A grunt takes three mediums or six lights, and still one heavy *(amended again 2026-12-11, GB-022: the bruiser so; the speedster, the fast and fragile one, two mediums or four lights, and still one heavy)* *(amended 2026-12-11: every heavy fells every weak enemy in one blow, because the heavy's launch is the moment Orb loved; it was "survives one heavy")* | Twelve fodder in 8 to 16 s alone (was 4 to 8 s at toughness 1). A grunt takes one heavy, or 3 or more presses without one | `pack.<kind>.worth` (toughness); `pack.twoPlayers.toughMul`. Leave `blow.worth` (light 1, medium 2.5, heavy 6) alone: it's the brawl's own | Encounter, through the EP (`data/fight/horde.json` was landed by Simulation) |
| 2 | **The blow that fells flies.** This is the moment Orb loved: a heavy sends a weak enemy into the town | At least half of falls come from a medium or a heavy (they fly), and at least a third from a heavy. Reported, not banded: the share of heavy falls that hit a structure or dig a crater. *(2026-12-11: in a town, 25 to 45% of heavy falls go down into a roof; `rulings-2026-12-11.md` §1)* | Toughness (target 1), `blow.sendBh` (medium 1, heavy 3); the roof send and the start beside a town | Encounter, with World |
| 3 | **They push back, and you can read it.** Every fodder that lives 2 s gets a fair chance to swing, a heavy is a commitment you make after reading the tells, and mashing loses | Body lost 20 to 45% alone. At least 30 wind-ups a minute. The X-only pad loses at least as much as the Medium pad and clears no more than 20% faster *(2026-12-11: against the mixed pad; a grunt's wind-up shrugs a light, `rulings-2026-12-11.md` §2)*. Reported: the share of the Medium pad's heavies spoiled by a pack blow (about 1 in 4 or fewer is right) | `play.perPlayer` (lanes), `play.gapTicks`, `play.spacingTicks`, `play.settleTicks`, `pack.<kind>.blow.damage`, `pack.<kind>.blow.windup` (never shortened by the level) | Encounter |
| 4 | **The run builds.** Wave 1 is short and teaches. Each wave is a little longer and has more grunts. Wave 8 is the longest and hardest | The run takes 6 to 9 minutes alone, aiming near 7:30 to 8:00. *(2026-12-12: 7:00 or more is accepted as it stands, `rulings-2026-12-11.md` §10.)* Wave 1 takes 30 to 40 s, waves 2 to 7 rise from about 40 to 60 s, and wave 8 takes 60 to 80 s. Two or more in the fight at least 60% of each wave, and none at most 10% | `waves[]` (the count of each kind), `rest.ticks` (10 s), `respawn.ticks` and `staggerTicks`, `two.countMul`. `cap.seconds` (12:00) stays above the longest run | Encounter |
| 5 | **Two players feel as busy as one** | Each loses 10 to 35%. Nobody has a weak enemy in reach for more than 35% of a wave. The run takes 6 to 8 minutes | `pack.twoPlayers.toughMul` (1.5), `gapMul` (0.8), `two.countMul` (1.2) | Encounter |
| 6 | **The view holds still enough to aim** | Camera's own rows. For the world's swing, section 3's rows | Camera's framing; the swing's asks (section 3) | Camera; Encounter for the swing's asks |

**The trade to watch:** tougher enemies live longer, so more of them swing. Body lost will rise when target 1 lands. If it passes 45%, the first lever is the lane gap (`gapTicks`), not damage, because a busier pack with the same blows reads better than harder hits.

## 3. The swinging ring with several chasers

The ring is the loop round the planet through you and your target. The swing is that loop tilting as your target moves off it. In Pile-On, three bodies circle you at 2 to 4 body heights and never stand still, by design. If every body could tilt the ring, it would never settle.

**Is a swing toward a chasing enemy wanted, or noise? Noise, unless that enemy is your target.** The swing should show the fight you chose, and Orb asked that your target never changes by surprise. A ring that leans toward whoever is chasing you is a surprise target in the scenery.

**The rules (first values):**
1. **The ring runs through you and your target** (the kept target, `target.enabled`). An enemy that isn't your target never tilts it, however close it gets or however often it swings at you.
2. **A small drift doesn't tilt it.** Your target must stay more than 15° off the ring for half a second (30 ticks) first. Then the ring tilts at the brawl's slow rate (10° a second at its peak, on Camera's ramps) and rests once the target is back within 5°. *(Withdrawn 2026-12-14: never built, and it couldn't fire, because every body stands on the ring. In its place the player turns their own path with the right stick while nobody is in reach: `rulings-2026-12-14.md` section 2.)*
3. **A change of target doesn't swing the ring by itself.** The new target is judged by rule 2, the same as the old one. A string of knock-outs therefore never whips the ring round.
4. **With nobody as your target, the ring holds still** until a press takes one.
5. **Hold to go** (step 5) uses the chase's swing toward your target's arrival (45° a second), as in a one-on-one chase. It's your own flight.
6. **A knocked-out weak enemy gets no launch swing.** You aren't following it: its place refills in 2 ticks and your fight goes on where you are *(confirmed 2026-12-11, GB-019: at the fall, while its flight goes on; `rulings-2026-12-11.md` §2)*. The heavy that felled it may take the small jolt (3° to 8°), under the small class's own score and its one-second floor (`docs/world/ring-any-angle/game-design.md` §10, "The small class"). That keeps the weight of the blow without a turn.
7. **With two players, the ring is shared** (the sim has one line). It follows the pair's middle, and tilts only when both players' targets lie off it on the same side for half a second. So one player's fight never swings the other's view. This is a first value for Encounter and Camera to judge.

**Rows** (reported on a Medium run alone and one with two, after the build; no runs now):
- 0 swings asked by a body that isn't a player's target;
- 0 launch swings for a weak enemy;
- the ring's target-following tilts are at most one every 10 s on average, and no two start within 1 s;
- across a run, the big and small swings stay inside the rate law's totals (6 to 12 big, 12 to 30 small, for a run of about 7 minutes).

**Who builds it:** Encounter, for what asks a swing and when (`DirSwing`). The rates are mine (`data/fight/swing.json`, `causes`) and the ramps are Camera's. Camera's own framing thrash is separate work. This takes away the world's half of it.

## 4. The first three changes worth making

In this order. Each is a change of values plus section 3's swing rules, behind the switches that already exist (Pile-On off on main).

1. **Tougher weak enemies (target 1).** Fodder toughness 1 to **3**, and grunts 4 to **8** *(amended 2026-12-11: bruisers 6 and speedsters 4, so one heavy still fells them; Encounter's second cut)*. Two players keep × 1.5. If Encounter's first value meets target 1, use theirs. *Why first:* it's Orb's own ask. It also makes the heavy the one-press feller, which turns more falls into launches into the town (target 2), and it makes mashing lose (target 3).
2. **Fewer bodies, shaped into a building run (target 4), landed with change 1.** Without it, the run roughly doubles and runs into the 12:00 backstop. Cut each wave's count so the Medium pad's run lands near 7:30 to 8:00, probably near half today's 621 bodies. Shape the waves to target 4's lengths: a short fodder-only wave 1, and the grunt share rising to wave 8. Encounter's trial model (it was within 10% of the reads) sets the counts.
3. **The ring follows your target only (section 3).** It needs the kept target switched on, as it is in the trial build Orb played. *Why now:* it's the half of the "camera thrashes" complaint that the world's swing causes, and it costs no new art.

**Not yet:** more than three at a time, enemies who shoot, and energy for a knock-out (Orb's question 6). Those wait for Orb's next play of the tuned run.
