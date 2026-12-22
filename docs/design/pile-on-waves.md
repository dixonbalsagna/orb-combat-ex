# Pile-On, wave 1 to wave 10: each wave a different problem

Owner: Game Design. 21 December 2026. Paper only; nothing here is built or played. Every number is a *first value* unless it says otherwise.

**The test:** after a run, Orb and Orb 2 can each say what was different about every wave, without having been told.

## Why waves feel alike today

**A wave is a bag.** Each time a place opens, the game draws the next enemy's kind at random from what the wave has left, and its side at random. It arrives level with you, about half a second later, alone. So wave 7 is wave 4 with different odds and tougher bodies. Nothing arrives *as* something.

## The change: sets

**A set is up to three enemies who arrive together on purpose:** who, from where, how far apart. Each wave has one set of its own, and it comes three times:

1. **To show it,** early.
2. **With company,** in the middle.
3. **At its hardest,** to end the wave.

- **Between sets, fodder trickle in** as today. The wave's total toughness stays today's for that place in the run, so its length should hold. I found no read of wave length with the new toughness and juggling on, so QA takes one first.
- **A set waits until nobody unbroken is left,** so it's seen arriving. Nothing else comes until its last enemy breaks.
- **Nobody can hold the wave up.** When one unbroken enemy is left, the next arrive anyway after **10 s with nobody landing a hit on it, or 30 s whatever happens.** They come as company: the straggler keeps its place, and the set's third enemy waits for it to break. Fighting it restarts the 10 s, so a bruiser you're working on isn't cut short.
- **You never have to look for it.** Enemies fly to you. Past 30 bh one turns to whichever player is nearest, and in Orb's build one left behind flies flat out to catch up. The clock covers one that gets stuck.
- **Then two quiet seconds.** The last enemy of a set is the one you get to play with: juggle it, pass it, slam it. Those seconds are the set's reward, and the room a pass needs.
- Sides are still drawn, so a wave isn't the same twice. At most three enemies are up at once, as now. **You are never moved.**

## The ten waves

| # | The set | How it arrives | The problem | Passes |
| ---: | :--- | :--- | :--- | :---: |
| 1 | 2 fodder | One after the other, from in front | None. Break one, keep it up, slam it | Good, to learn |
| 2 | 3 fodder | Both sides at once | One is always behind you | Poor |
| 3 | **1 bruiser,** 2 fodder ahead of it | In front, the bruiser last | It guards its front. Go round it or charge | **Great** |
| 4 | 3 speedsters | One side, a third of a second apart | They hit from over twice as far away. Block or dodge on time, then punish; mashing loses | Poor |
| 5 | 1 bruiser, 2 fodder | From the houses, at roof height | Every launch has a building behind it. What do you throw them through? | Good |
| 6 | 2 fodder, 1 speedster | From straight above | They hold the height. Strike up, or climb and slam them a long way down | Good |
| 7 | 1 bruiser, 2 speedsters | The bruiser in front, the speedsters from the other side | Who first? The bruiser holds you still for the other two | Poor |
| 8 | **2 bruisers,** nobody else | One each side | Alone: break one guard while the other swings. Together: a bruiser guards the player it's facing, so its back is your partner's | **Best** |
| 9 | Fodder, no sets | Three up at all times, every side, no quiet | No time to finish anyone. Charges and beams clear; juggling gets you hit | Poor, on purpose |
| 10 | **The last three sets this run has played,** then **3 bruisers** | As they came, then from above | Everything so far, in order | **Best,** in the last set |

**Rules that go with it:**
- **Short runs keep the best waves.** A run always has 1 and always ends on 10. The rest join in this order: 3, 9, 8, 4, 5, 2, 7, 6. So **the default six-wave run is 1, 3, 4, 8, 9 and 10.** *Today it never plays rows 3 and 6, and 9 and 10 only exist in a long run.* A run of 11 plays wave 3 again before 9, and a run of 12 plays 3 and 4 again.
- **From four waves up, 9 always comes just before 10.** Two bruiser waves in a row, 8 then 10, is all thinking and no release. The flood breaks that up, and its lack of quiet makes the finale's quiet seconds feel earned. The ten-second rest between waves stays, so there's a breath on both sides of it.
- **Wave 5 is the one the default run gives up,** because it needs houses nearby. Without them it's wave 3 again. Fights near a town still draw the pack to the houses' side in every wave, as now.
- **The bruiser's guard belongs to its set,** not to "wave 3 onward". Otherwise a short run meets the guard wave with no guard.
- **No houses in reach on wave 5?** The set comes from in front, and the wave is a plain bruiser wave.
- **Knocking enemies into each other** (the body-hit piece) isn't in yet. When it lands, 8 and 9 gain most.

## Two new enemies, at most

**1. The marksman.** *It makes one of you leave the crowd.*
- It stands off at about 20 bh, just past a lunge, and lobs a slow shot in an arc, with a glow and a sound first. It throws only from inside its target's picture, and it uses one of the pack's normal turns to attack.
- It doesn't run, and it breaks like fodder. The cost is the trip, or a beam through the crowd.
- It's one of the three goons Orb asked for (bruiser, marksman, speedster; `docs/ep/vision.md`), and the only one not built. Combat's sketch stands at 6 to 10 bh and backs away. This one stands further out and stays put.
- **Where:** in place of one fodder in 5, 7 and 9.
- **About 2.25M:** Encounter 1M, Art and Animation 0.5M, Combat, Audio and QA 0.25M each.

**2. The beam captain.** *It makes one of you answer a beam while the other breaks it up.*
- One tough enemy, last in a wave. It charges a beam at one player with a long, plain tell. Answer it and it's a **clash,** Pile-On's first, or fly clear. The other player hits the captain while its hands are full.
- **Where:** it ends 8 and 10.
- It's the bigger job: Pile-On rules out any exchange today (QA's row G6), and this clash has to run while the pack and your partner keep moving.
- **About 5.25M,** after the clash's B1 and B4 (`co-op-setups.md` §13): Encounter 2M, Art and Animation 1M, Simulation 0.75M, Combat, QA, and VFX with Audio 0.5M each.

## Order, owners and checks

**Sets first, then the marksman, then the captain.** The sets use enemies that exist, and they may be enough.

**The sets are about 2.75M:** Encounter 1.5M (sets in the wave data, arrival by side, height and spacing, the wait, the quiet, the run's order), QA 0.5M, and Tools (schema, trial row), Combat (spacing) and Audio (a sound from the set's side) 0.25M each. They need nothing from co-op's rule. Build them beside co-op's C3 and C4, because passes will happen in the quiet seconds.

| QA's row | Target |
| :--- | :--- |
| Switch off: the match's hash | Unchanged |
| Wave length, one player and two, before and after | Reported; the six-wave run for two at Medium stays in 10 to 15 min |
| Body lost alone at Medium | 20 to 45%, as now |
| Up strikes, blocks and dodges, charges, and blows from behind, by wave | Each stands out in the wave that asks for it (6, 4, 3, 8) |
| Passes tried and hit, by wave | Most in 3, 8 and 10 |
| Sets the clock brought in, 10 s and 30 s apart; the longest one enemy was left alone | Reported. The 30 s should be rare: if it isn't, bruisers take too long to break |

**The risk:** the computer player mashes, so it can't show whether a wave asks a new question. Only Orb and Orb 2 can.
