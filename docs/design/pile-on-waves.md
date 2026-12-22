# Pile-On's waves: each one a different problem

Owner: Game Design. 21 December 2026, third cut, on QA's first reads (`docs/qa/runs/8f7bffde/pile-reads/README.md`: one player, a scripted pad, five runs). Paper only; nothing here is built or played. Every number is a *first value* unless it says otherwise. **What waits on QA's two-player read is marked (two).**

**The test,** after a run: can Orb and Orb 2 each say what was different about every wave, without having been told? And **which wave would you ask for again?**

## Why waves feel alike today

**A wave is a bag.** Each time a place opens, the game draws the next enemy's kind at random from what the wave has left, and its side at random. It arrives level with you, about half a second later, alone. So wave 7 is wave 4 with different odds and tougher bodies. Nothing arrives *as* something.

## The change: sets

**A set is up to three enemies who arrive together on purpose:** who, from where, how far apart. Each wave has one of its own.

- **It comes three times,** with about seven fodder before each (ten for two players). The first is plain, so you can read it. The last is the wave's hardest, and ends it.
- **It arrives when nobody unbroken is left,** so you see it come.
- **Nothing else comes until the whole set is down.** While its last enemy is in the air, or bouncing on the ground, the time is yours. Slam it at once and there's no wait. Pass it around and you've bought the time yourselves. The juggle's own limits keep it short.
- **Nobody can hold the wave up.** When one unbroken enemy is left, the next arrive anyway after **30 s.** (A second clock, 10 s with nobody hitting it, is cut on Encounter's advice: an unbroken enemy comes to you anyway. It comes back if QA sees people stall.) The straggler keeps its place among the three.
- **You never have to look for it.** Enemies fly to you, and past 30 body heights (bh) one turns to whichever player is nearest.
- Sides are drawn where the table doesn't say. At most three unbroken enemies are up at once, as now. **You are never moved.**

## The ten waves

| # | The set | How it arrives | The problem | Passes | Family |
| ---: | :--- | :--- | :--- | :---: | :--- |
| 1 | 3 fodder: **the town** | From the houses, at roof height, one after the other. The first set opens the wave | Break one and keep it up. What do you throw it through? | Good, to learn | Town |
| 2 | 3 fodder | Both sides at once | One is always behind you | Poor | Crowd |
| 3 | **1 bruiser,** 2 fodder ahead of it | In front, the bruiser last | It guards its front, and light hits count half. **Alone:** B, a charged hit or a beam goes straight through. **Together:** it faces one of you, and the other has its back | **Great** | Guard |
| 4 | 3 speedsters | One side, a third of a second apart | They hit from over twice as far away. Block or dodge on time, then punish; mashing loses | Poor | Speed |
| 6 | 2 fodder, 1 speedster | From straight above | They hold the height. Strike up, or climb and slam them a long way down | Good | Air |
| 7 | 1 bruiser, 2 speedsters | The bruiser in front, the speedsters from the other side | Who first? The bruiser holds you still for the other two | Poor | Speed |
| 8 | **2 bruisers,** then 3 to end it | One each side | **Alone:** charge through one while the other swings. **Together:** swap, and each hits the back of the one facing the other | **Best** | Guard |
| 9 | Fodder, no sets: **the stampede** | A new one the moment one breaks, from every side | They fall in half the hits, and there are twice as many. No time to juggle anyone | Poor, on purpose | Crowd |
| 10 | **Bruisers from above:** one, then two, then three | Together, straight down | The finale. Every guard you've learned to break, at once | **Best** | Guard |

**There is no wave 5 any more:** it became wave 1. The other numbers stay, so nobody's notes break.

## Which waves a run gets

**The sets are authored. The run is drawn,** from the match's seed, so both computers and a replay get the same one.

- **1 is always first and 10 always last.**
- **From four waves up, 3 is always second.** It teaches the guard that the finale is made of.
- **Then a climb: middle waves (2, 4 and 6), then late ones (7, 8 and 9),** shuffled inside each group. From five waves up, the wave before 10 is always a late one.
- **Two waves of one family never touch.** That's what stops samey neighbours, and it's one column of data. It also means 8 is never right before 10: two bruiser waves in a row need a release between them.

**The default six-wave run** is one of seven to start with, such as 1, 3, 4, 8, 9, 10, and one of twenty once wave 7 is in (*counted by script*). Toughness still climbs by the wave's place in the run, as today, and the guard belongs to the set, not to "wave 3 onward".

**Other lengths:** one wave is just 10; two are 1 and 10; three are 1, a middle one and 10. A run of nine or more climbs twice before 10, so a wave can come back once, tougher. Every length from 1 to 12 has runs that keep the rules, with wave 7 or without.

**Wave 7 isn't in the first build, and stays out of the draw until the stick clicks for choosing a target are on.** Pointing works today, and its two groups come from opposite sides to help. But it's the one wave that is about choosing.

## How long a wave is

**Six waves isn't too many. The waves are too long,** and they grow twice over: more bodies, and each one tougher. Alone they took 1:52, 2:25, 2:48 and 3:15 (*measured*). Carried on, six come to **19 or 20 minutes** with the rests (*arithmetic*).

**So every wave is about the same size: 200 of toughness, before its place in the run makes each body tougher** (180 for wave 1; today it's 216 rising to 454). That's about 30 bodies. A wave gets harder by its set, not by going on.

| Six waves, one player | 1st | 2nd | 3rd | 4th | 5th | 6th | With rests |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Today (*measured*, the last two *arithmetic*) | 1:52 | 2:25 | 2:48 | 3:15 | about 4:00 | about 5:00 | 19 to 20 min |
| New (*arithmetic*, at the speed measured) | 1:35 | 1:45 | 1:45 | 1:55 | 2:05 | 2:10 | **about 12 min** |

- Waiting for a whole set to be down adds perhaps a minute.
- **For two (two):** they face 1.5 times the bodies, each 1.25 times as tough, so nearly twice the work between two. If they work twice as fast as one, it's about 11 minutes; at one and a half times, about 15. **If the read says over 15, the 1.5 comes down first.**
- **The body lost alone will fall,** because the run is shorter. If it drops under 20% at Medium, the pack attacks more often (`gapTicks`). It doesn't get longer.

**The time limit is too short, today.** It's 180 s a wave and the clock runs through the rests, so six waves end at 18:00. A lone player at the measured speed would be stopped in the last wave. **It goes to 300 s a wave** (rulings 12-20 §4), because it's there for a run that has stalled.

**If a copy ships with the old waves, its default is four,** about 12:30 alone (*arithmetic*). It's provisional **(two).**

## Wave 1 and the town

**The town is only there at the start.** A house was in reach at the start of wave 1 in five runs of five, of wave 2 in none, and of wave 3 in one (*measured*). The second cut had the town wave second or third, where it would hardly ever have had a town.

- **So the town opens the run.** Every run in Orb's build already starts beside one, where the planet has one, and the first set comes at once, while it's still there. It costs nothing, and Orb's "careening into buildings" is the first thing you do.
- **The fight will drift off during the wave.** A set comes from the houses while one is in reach, and from in front when none is. QA reads how long that lasts.
- **No other wave needs a town.** Bringing the fight back to one isn't needed, so there's nothing to ask Orb.

## Wave 9: what five or six at once would take

- **What limits it:** the cost of each body (saving a 13-body Pile-On takes about 1.3 ms, *measured* by Simulation, nearly all of it the bodies), the camera's weights, which are five wide, and the screen's edge, which has four markers.
- **Not a limit:** room in the code (Encounter's tightest number holds 32), and more enemies wouldn't hit you more, because attacks are limited per player.
- **The price:** Encounter's guess was 3M to 5M for six to eight. Too much for one wave.
- **So it floods by speed.** A broken enemy leaves its place at once, so three fresh ones can be up while several are still flying. It's renamed the stampede, because that's what it is. If it's the wave Orb asks for again, six at once is the next step.

## Two new enemies, at most

**1. The marksman** (if Orb says yes). *It makes one of you leave the crowd.*
- It stands off at about 20 bh, just past a lunge, and lobs a slow shot in an arc, with a glow and a sound first. It throws only from inside its target's picture, and it uses one of the pack's normal turns to attack.
- It doesn't run, and it breaks like fodder. The cost is the trip, or a beam through the crowd.
- **Any blow that meets its shot knocks it away.** Straight back at the marksman is the obvious fun, but Orb asked for the opposite on 2 October: "deflecting energy attacks shouldn't reflect back at the opponent but deflect them off in a random direction with a payoff of seeing it hit the ground elsewhere and explode." So it flies wild, unless Orb wants this one shot to be the exception.
- It's one of the three goons Orb asked for, and the only one not built. **Where:** in place of one fodder in 2 and 9, and beside the bruiser in 7.
- **About 2.5M:** Encounter 1.25M, Art and Animation 0.5M, Combat, Audio and QA 0.25M each.

**2. The beam captain** waits until the sets have been played. *It makes one of you answer a beam while the other breaks it up.*
- One tough enemy that ends wave 8. It charges a beam at one player with a long, plain tell. Answer it and it's Pile-On's first **clash,** or fly clear. The other player hits it while its hands are full.
- Pile-On rules out any exchange today (QA's row G6), and this clash has to run while everyone else keeps moving. **About 5.25M,** after the clash's B1 and B4 (`co-op-setups.md` §13).

## Owners and checks

**One switch: old waves or new,** as a row on the host's page in the trial build, so Orb can play both in one copy.

**About 3.5M:** Encounter 2M, its own quote (the sets, how they arrive, the whole-set wait, the straggler clock, the draw, the new sizes), QA 0.5M, and Tools (schema, trial row), Combat (spacing, the stampede's toughness), Audio (a sound from the set's side), and UI with Netcode (the host's row) 0.25M each. It needs nothing from co-op's rule. Build it beside co-op's C3 and C4.

**The cheapest piece Orb could feel: about 1M,** a run that is always waves 1, 3, 8 and 10. It has the whole idea, each wave a different problem, and it builds the three missing parts once: knowing when a whole set is down, three new ways to arrive, and resizing by sets when a player joins or leaves. It leaves out the draw, the stampede and the speedsters. **I'd start there.**

| QA's row | Target |
| :--- | :--- |
| Switch off: the match's hash | Unchanged |
| The same seed: the same run on both computers and in a replay | Always |
| Runs that break a draw rule, every length from 1 to 12, 1,000 seeds each | 0 |
| Wave length, one player and two, before and after | Reported; a six-wave run at Medium takes 10 to 15 min, alone or for two |
| Runs at Medium that end on the time limit | 0 |
| Body lost alone at Medium | 20 to 45%, as now |
| Enemies that arrived while a set was still in the air, the straggler clock aside | 0 |
| Longest wait between a set's last break and the next arrival | Reported |
| Sets the 30 s clock brought in | Reported; it should be rare |
| Wave 1: how long a house stays in reach, and sets that came from houses | Reported; the time in reach before building |
| Up strikes, blocks and dodges, charges, and blows from behind, by wave | Each stands out in the wave that asks for it (6, 4, 3, 8); bodies through buildings in 1 |

**The risk:** the computer player mashes, so it can't show whether a wave asks a new question. Only Orb and Orb 2 can.
