# Pile-On's waves: each one a different problem

Owner: Game Design. 21 December 2026, second cut (the stand-in's read of the first, sent by the EP). Paper only; nothing here is built or played. Every number is a *first value* unless it says otherwise.

**The test,** after a run: can Orb and Orb 2 each say what was different about every wave, without having been told? And **which wave would you ask for again?**

## Why waves feel alike today

**A wave is a bag.** Each time a place opens, the game draws the next enemy's kind at random from what the wave has left, and its side at random. It arrives level with you, about half a second later, alone. So wave 7 is wave 4 with different odds and tougher bodies. Nothing arrives *as* something.

## The change: sets

**A set is up to three enemies who arrive together on purpose:** who, from where, how far apart. Each wave has one of its own.

- **It keeps coming back,** with about six fodder between (nine for two players). That's five to seven times in a default run's later waves, at today's wave totals. The first comes plain, so you can read it. The last is the wave's hardest, and ends it.
- **It arrives when nobody unbroken is left,** so you see it come.
- **Nothing else comes until the whole set is down.** While its last enemy is in the air, or bouncing on the ground, the time is yours. Slam it at once and there's no wait. Pass it around and you've bought the time yourselves. The juggle's own limits keep it short.
- **Nobody can hold the wave up.** When one unbroken enemy is left, the next arrive anyway after **10 s with nobody landing a hit on it, or 30 s whatever happens.** The straggler keeps its place among the three.
- **You never have to look for it.** Enemies fly to you, and past 30 body heights (bh) one turns to whichever player is nearest.
- Sides are drawn where the table doesn't say. At most three unbroken enemies are up at once, as now. **You are never moved.**

## The ten waves

| # | The set | How it arrives | The problem | Passes | Family |
| ---: | :--- | :--- | :--- | :---: | :--- |
| 1 | 2 fodder | One after the other, in front | None. Break one, keep it up, slam it | Good, to learn | |
| 2 | 3 fodder | Both sides at once | One is always behind you | Poor | Crowd |
| 3 | **1 bruiser,** 2 fodder ahead of it | In front, the bruiser last | It guards its front, and light hits count half. **Alone:** B, a charged hit or a beam goes straight through. **Together:** it faces one of you, and the other has its back | **Great** | Guard |
| 4 | 3 speedsters | One side, a third of a second apart | They hit from over twice as far away. Block or dodge on time, then punish; mashing loses | Poor | Speed |
| 5 | 3 fodder | From the houses, at roof height | Light bodies with a town behind them. What do you throw them through? | Good | Town |
| 6 | 2 fodder, 1 speedster | From straight above | They hold the height. Strike up, or climb and slam them a long way down | Good | Air |
| 7 | 1 bruiser, 2 speedsters | The bruiser in front, the speedsters from the other side | Who first? The bruiser holds you still for the other two | Poor | Speed |
| 8 | **2 bruisers,** then 3 to end it | One each side | **Alone:** charge through one while the other swings. **Together:** swap, and each hits the back of the one facing the other | **Best** | Guard |
| 9 | Fodder, no sets: **the stampede** | A new one the moment one breaks, from every side | They fall in half the hits, and there are twice as many. No time to juggle anyone | Poor, on purpose | Crowd |
| 10 | **Bruisers from above:** one, then two, then three | Together, straight down | The finale. Every guard you've learned to break, at once | **Best** | Guard |

## Which waves a run gets

**The sets are authored. The run is drawn,** from the match's seed, so both computers and a replay get the same one.

- **1 is always first and 10 always last.**
- **Three bands, played in order and shuffled inside:** early 3 and 5; middle 2, 4 and 6; late 7, 8 and 9.
- **From four waves up, 3 and 5 are always in.** 3 teaches the guard the finale is made of. 5 is Orb's "careening into buildings".
- **From five up, the wave before 10 is a late one,** so the run climbs into the finale.
- **Two waves of one family never touch.** That's what stops samey neighbours, and it's one column of data. It also means 8 is never right before 10: two bruiser waves in a row need a release between them.

**The default six-wave run** is one of five to start with, and 1, 3, 5, 8, 9, 10 is one of them. It becomes fourteen once wave 7 is in (*counted by script*). Toughness still climbs by the wave's place in the run, as today, and the guard belongs to the set, not to "wave 3 onward". The shortest runs are fixed: one wave is just 10, as today's is just the last; two are 1 and 10; three are 1, 5 and 10. A run longer than the waves it has plays a middle one again, never beside itself.

**Wave 7 stays out of the draw until the stick clicks for choosing a target are on.** Pointing works today, and its two groups come from opposite sides to help. But it's the one wave that is about choosing.

## Wave 5 and the town

**A run already starts beside a town,** at a spot picked for its houses (ten or more in reach where the planet has one; in Orb's build). So 5 comes second or third, while that town is still there.

**The turn between waves can't do this job as it is.** It puts a town *behind* the fight, as a view. It doesn't put one under it. Making it lay a town along your path is possible, about 0.5M more, and it bends ADR 0014's "a backdrop to look at". Worth asking Orb only if the start town isn't enough.

If no house is within reach when 5 is due, it trades places with the next wave that keeps the rules. If there's none, it comes from in front. QA reads how often.

## Wave 9: what five or six at once would take

- **The slots are the wall.** Two players, three enemies and eight for bodies in flight make 13. By Encounter's arithmetic that's all some of the game's packed numbers can hold.
- **Also:** the camera's weights are five wide, and the screen's edge has four markers.
- **Not the wall:** the frame cost on Orb's PC looks small on old figures, and more enemies wouldn't hit you more, because attacks are limited per player.
- **The price:** Encounter's guess was 3M to 5M for six to eight. Too much for one wave.
- **So it floods by speed.** A broken enemy leaves its place at once, so three fresh ones can be up while several are still flying. It's renamed the stampede, because that's what it is. If it's the wave Orb asks for again, six at once is the next step.

## Two new enemies, at most

**1. The marksman** (if Orb says yes). *It makes one of you leave the crowd.*
- It stands off at about 20 bh, just past a lunge, and lobs a slow shot in an arc, with a glow and a sound first. It throws only from inside its target's picture, and it uses one of the pack's normal turns to attack.
- It doesn't run, and it breaks like fodder. The cost is the trip, or a beam through the crowd.
- **Any blow that meets its shot knocks it away.** Straight back at the marksman is the obvious fun, but Orb asked for the opposite on 2 October: "deflecting energy attacks shouldn't reflect back at the opponent but deflect them off in a random direction with a payoff of seeing it hit the ground elsewhere and explode." So it flies wild, unless Orb wants this one shot to be the exception.
- It's one of the three goons Orb asked for, and the only one not built. **Where:** in place of one fodder in 5, 7 and 9.
- **About 2.5M:** Encounter 1.25M, Art and Animation 0.5M, Combat, Audio and QA 0.25M each.

**2. The beam captain** waits until the sets have been played. *It makes one of you answer a beam while the other breaks it up.*
- One tough enemy that ends wave 8. It charges a beam at one player with a long, plain tell. Answer it and it's Pile-On's first **clash,** or fly clear. The other player hits it while its hands are full.
- Pile-On rules out any exchange today (QA's row G6), and this clash has to run while everyone else keeps moving. **About 5.25M,** after the clash's B1 and B4 (`co-op-setups.md` §13).

## Owners and checks

**One switch: old waves or new,** as a row on the host's page in the trial build, so Orb can play both in one copy.

**About 3M:** Encounter 1.5M (the sets, how they arrive, the whole-set wait, the straggler clock, the draw), QA 0.5M, and Tools (schema, trial row), Combat (spacing, the stampede's toughness), Audio (a sound from the set's side), and UI with Netcode (the host's row) 0.25M each. It needs nothing from co-op's rule. Build it beside co-op's C3 and C4.

| QA's row | Target |
| :--- | :--- |
| Switch off: the match's hash | Unchanged |
| The same seed: the same run on both computers and in a replay | Always |
| Runs that break a draw rule, every length from 1 to 12, 1,000 seeds each | 0 |
| Wave length, one player and two, before and after | Reported; the six-wave run for two at Medium stays in 10 to 15 min |
| Body lost alone at Medium | 20 to 45%, as now |
| Enemies that arrived while a set was still in the air, the straggler clock aside | 0 |
| Longest wait between a set's last break and the next arrival | Reported |
| Sets the clock brought in, at 10 s and at 30 s | Reported; the 30 s should be rare |
| Wave 5 with a house in reach as it starts | Reported before building, at the second and third places |
| Up strikes, blocks and dodges, charges, and blows from behind, by wave | Each stands out in the wave that asks for it (6, 4, 3, 8) |

**The risk:** the computer player mashes, so it can't show whether a wave asks a new question. Only Orb and Orb 2 can.
