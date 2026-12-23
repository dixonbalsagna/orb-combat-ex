# Where a fight starts

Game Design, 22 December 2026, on the Executive Producer's ask. Goes with [planet-history.md](../research/planet-history.md) and [planets-worth-fighting-on.md](planets-worth-fighting-on.md). A proposal: nothing is built. 1 bh is a body height (75 units). All numbers are *first values*.

**The rule: the game deals starts like cards, five to a deal, one for each family of ground.** Play a deal through and you've fought on all five.

| Card | Share of land | How often you start there |
| :--- | ---: | ---: |
| **Folded range** | 5% | 1 in 5 |
| **Lava, then rift,** taking turns | 1% each | 1 in 5 |
| **Worn range, then old high ground,** taking turns | 24% and 17% | 1 in 5 |
| **Old sea bed** | 12% | 1 in 5 |
| **River and desert beds,** wet and dry taking turns | 37% | 1 in 5 |

So the rare three get **40% of starts. By chance they'd get about 10%.** I stop at 40 because a range only looks special next to a plain.

## 1. Choosing the spot

1. **The card's ground is where you stand,** not somewhere down the line: a patch at least 20 bh long, within 30 bh of the start. When a big launch turns the line, the ground under you stays, and what lay ahead doesn't.
2. **It's fair:** both fighters standing on the same ground, within 2 bh of the same height, neither nearer a drop, on a slope under 45°. In a range, that means a valley or a shoulder. It also needs 20 bh beyond each fighter that climbs no more than 15°, so either can throw the other along the ground ([rulings-2026-12-22.md](rulings-2026-12-22.md) §5).
3. **It's different from last time:**
   - never the same card twice running (by chance, the same rock comes up twice running 24% of the time);
   - at least 300 bh from your last five starts on that planet.
4. **If the planet has no such spot,** the card waits for the next match and the next card is played.

Pick from the points the planet already makes while loading, not by blind tries: 48 random spots find lava or a rift that close on only 47% of planets.

**The match itself never sees the cards.** It's given a planet and a spot, so replays and online play agree.

## 2. The first two minutes

A duel makes about four big sends in two minutes. On paper, half of fights never go farther than 150 bh from the start in that time, and three quarters stay within 200. So the promise covers **150 bh each way along the line:**

| What the line crosses | By chance | Target |
| :--- | ---: | ---: |
| Three kinds of rock or more | 74% | 90% |
| A change of rock within 50 bh, on one side or the other | 67% | 90% |
| Sea on no more than a third of it, **and on no more than a third of the ground within 150 bh all round** | 64% (both) | 100% |
| One of the three spots (canyon, frozen lake, cliff city) within 100 bh, once built | not counted | 80% |

**The sea rule goes all round because the line turns.** It isn't a rule for the whole side of the planet: only 17% of spots would pass, and none at all on 2 of 12 planets. Instead, **find three spots that fit and take the one with the least sea on its side.** That brings the side from 42% sea to 35%, and coasts stay in the game ([sea.mjs](runs/where-a-fight-starts/sea.mjs)).

Apart from that, nothing is promised after the line turns, and nothing is steered. No marker, pull or bent send, as already ruled.

## 3. When a town is wanted

| | Town |
| :--- | :--- |
| **Duel** | Its edge 32 to 100 bh away, **in any direction.** It needn't be on the line, because a big launch can turn the line toward it. Today's limit is 41 bh, which probably rules out much of the high ground (World counts) |
| **Pile-On** | 32 to 41 bh away, as today, because wave 1 is the town wave. No later wave needs one. If the card and the town can't both be had, **the town wins** and the card waits. If no card fits, start as today. **A kind the host picked is different: the ground wins** (§5) |
| **Campaign** | Only when the episode asks for one |

## 4. The three modes

- **Duel:** all of the above.
- **Pile-On:** the same deal, shared with duels. You hardly travel, so §2's line matters less than the view: a range, a town or a peak within 80 bh in at least two directions, for the turns between waves to show.
- **Campaign:** a named place always wins: a home, the boss's ground, anywhere Orb names. For the other stages, the three offers stand on three different cards, and cards not yet fought on this episode come first. An episode has five stages, so a player who wants to can see all five.

## 5. What a host may pick

| Choice | What it does |
| :--- | :--- |
| **Surprise me** (the default) | The deal |
| **A kind of ground** | Any that this planet has. It doesn't use up a card. **In Pile-On the pick beats the town:** of the spots that fit, take the one nearest a town (still 32 bh clear of it), however far that is. With no house in reach, wave 1 comes from in front, as already ruled. A kind is missing only when the planet has no fair spot of it |
| **Anywhere** | Truly random dry land, nothing favoured: the far end of the dial Orb asked for |

**Rematch** stays in the same place. Whether the holes stay too is Orb's call (I say yes: [the-rematch.md](the-rematch.md)). **New match** deals the next card. Online, the host picks and the friend sees the choice before readying up.

## 6. What QA counts

| # | Row | Pass |
| ---: | :--- | :--- |
| 1 | 1,000 deals over 50 planets, no fights: starts on a range, lava or a rift | 35 to 45% |
| 2 | The same card twice running; the longest wait for lava or a rift | 0; 8 matches, plus any the card had to wait |
| 3 | Cards that had to wait because the planet had no spot | 10% or fewer, by planet size |
| 4 | §2's four targets | As listed |
| 5 | Duels: the town rows ruled on 7 December, read over whole deals | As they stand |
| 6 | Pile-On: a house in reach when wave 1 starts | Every run on Surprise me. Reported for a picked kind |
| 7 | Win rate by side, on each card | 45 to 55% |
| 8 | Any pairing's win rate on one card, against its own average | Within 5 points |
| 9 | The same planet and spot on two computers | The same start |

**If row 5 fails,** bring the duel's town limit down from 100 bh, and bring it back to me before changing the shares.

## 7. What I need, and how sure this is

- **World:** how many spots of each card pass §1 and §3 on each planet size, and whether a spot can be named by a number, as touch-downs are now.
- **UI:** the three choices in match setup.
- **Order:** after rock follows the plates. Lava needs the new plates switched on. Until then, rift plays its turns, and World says which other cards today's planet can fill.
- **Orb, once there's a picture of each card:** is 40% right?

**How sure:** the "by chance" figures are mine, counted on Research's prototype: 12 planets, 160 random spots each, straight lines, no town or slope rules ([count.mjs](runs/where-a-fight-starts/count.mjs), a second to run). The four sends come from an older read of 15 to 16 launches in an eight-minute match, and the paper fights go 20 to 120 bh a send, either way at random. The targets aren't measured, and nothing ran in the game.
