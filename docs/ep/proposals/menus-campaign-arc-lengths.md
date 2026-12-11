# Arc lengths and what they pay: a workshop page

**From Orb's stand-in, 10 December 2026.** Made with AI assistance. Nothing here is built, and every number is a first value to argue with. The numbers come from a small model anyone can re-run: `node prototype/campaign-toy/tools/arc-rewards.mjs`.

**Orb, 10 December:** "lets keep workshopping this, I really like this direction, I'd like wiggle room, like players might start off with single episode arcs, then progressively unlock the ability to choose to play through a longer multi-episode arc, which might reward players with significantly better bonuses than the same number of single episode arcs. maybe a four episode arc could be the maximum? I'd like to workshop this sort of thing against the distribution of awards of different rarities".

## 1. The idea in one picture

When you start a side story, you choose how long it runs. Longer arcs are unlocked by finishing shorter ones, and they pay better for the same number of episodes.

| Length | What it is | About | Opens |
| :--- | :--- | :--- | :--- |
| **1 episode** | A one-off: five fights and it is over | 45 minutes | From the start |
| **2 episodes** | An opener and a finale | An hour and a half | After finishing 2 one-offs |
| **3 episodes** | An opener, a middle and a finale. This is the arc the design has today | Two and a quarter hours | After winning 1 two-episode arc |
| **4 episodes** | An opener, two middles and a finale | Three hours | After winning 1 three-episode arc |

By that ladder the four-episode arc opens after about five hours of play. The main story is Orb's to write, so its arcs are whatever length Orb writes them. This choice is for side stories.

## 2. One rule to know first

The game's reward rules today say: no purchases, no loot boxes and **no reward rolls**. A reward is something you are shown and choose. "Rarity" today means how showy an item is, never its odds (`docs/design/unlocks.md`).

So I have shaped "the distribution of rarities" in the two ways that rule allows:

1. **What is on offer climbs.** After every won fight you pick one of three. Deeper into an arc, the three on offer are showier.
2. **The finale's promise.** Before you start an arc, its card says what the finale pays: "a rare" for two episodes, "a showpiece" for four. It is a promise, not a chance.

If Orb wants real odds on rewards, that is a change to a standing rule and needs Orb's word and Legal's read. Nothing below depends on it.

## 3. First values

Four tiers, plainly named: **Plain, Fine, Rare, Showpiece.**

**How showy each of the three on offer is, by episode of the arc:**

| Episode of the arc | Plain | Fine | Rare | Showpiece |
| :--- | ---: | ---: | ---: | ---: |
| 1st | 70% | 25% | 5% | none |
| 2nd | 55% | 32% | 12% | 1% |
| 3rd | 40% | 37% | 20% | 3% |
| 4th | 28% | 38% | 28% | 6% |

**The finale's promise, on top:** nothing extra for a one-off; 1 rare for two episodes; 2 rares for three; 2 rares and 1 showpiece for four.

**What one arc pays,** if you win every fight (five an episode, plus one pick at each episode's end) and always take the showiest of the three:

| Length | Plain | Fine | Rare | Showpiece | Rare or better |
| :--- | ---: | ---: | ---: | ---: | ---: |
| 1 episode | 2.1 | 3.1 | 0.9 | 0 | **0.9** |
| 2 episodes | 3.1 | 6.0 | 3.7 | 0.2 | **3.9** |
| 3 episodes | 3.4 | 8.4 | 7.5 | 0.7 | **8.2** |
| 4 episodes | 3.6 | 10.0 | 10.7 | 2.7 | **13.4** |

**The same four episodes, played four ways.** This is the table that answers "significantly better than the same number of single episode arcs":

| Four episodes as | Plain | Fine | Rare | Showpiece | Rare or better |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Four one-offs | 8.2 | 12.3 | 3.4 | 0 | **3.4** |
| Two arcs of two | 6.1 | 12.1 | 7.5 | 0.4 | **7.8** |
| A three and a one-off | 5.5 | 11.5 | 8.3 | 0.7 | **9.0** |
| One arc of four | 3.6 | 10.0 | 10.7 | 2.7 | **13.4** |

With these values, one arc of four pays about four times the rares of four one-offs, and it is the only dependable way to a showpiece. That may be too steep. Half that gap would still read as "significantly better". The dial is the table above it.

## 4. What I'd add that Orb hasn't asked for

1. **One-offs must stay worth playing.** If long arcs are better at everything, nobody plays a one-off once they are past it. I'd give one-offs their own kind of reward, for breadth: every arc is a new planet, so a one-off is the fastest way to stamps for places and planets seen, and to episode cards for the album. Long arcs pay in depth, one-offs pay in breadth.
2. **A long arc should risk something, but never the story.** A lost episode already airs as "to be continued" and nothing is erased. I'd add: the episode after a lost one offers what the lost one would have (the climb pauses for an episode), and the finale's promise is paid only when the finale is won. Leaving for the night costs nothing.
3. **Show the promise before the choice.** The length picker is four cards, each with its finale's promise on it, and the locked ones say what opens them. This is the same "see the reward before you choose" Orb asked for at points of interest.
4. **Tie the longest arcs to the biggest moments.** Orb wanted transformations kept back from a first playthrough, perhaps behind a feat. A fighter's next transformation level could be the showpiece that only a three- or four-episode finale promises.
5. **The planet should feel the length.** In a four-episode arc the damage from episode 1 is still there in episode 4. That is the best reason for a long arc that isn't a number, and the globe already shows it.

## 5. Things that push back

- **Four episodes may run out of story.** The design's own estimate is that the story pieces start to repeat in about the third episode with the launch cast. A four-episode arc needs more pieces from Narrative, or its fourth episode will feel like a rerun. Four as the most is right; I would not go past it.
- **Today's design says an arc is three episodes.** One to four, chosen by the player and unlocked in steps, is a change for Game Design to rule on. A one-off is already in the design as a single side episode.
- **"Bonuses" needs pinning down.** The standing rule is that nothing that makes a fighter stronger carries past a run, and only looks unlock. Orb's own fighter in the character toy does grow from run to run. Which of the two a "better bonus" is changes the whole balance question, so it is the first thing to ask.
- **One story for each fighter.** A fighter in a four-episode arc is busy for three hours of play. Other fighters are free, and the arc can be left and picked up.

## 6. Questions for Orb, one at a time

1. **What is a "better bonus": a showier look, or something that makes your own fighter stronger** (a new move, a transformation level)? I'd say both exist, with looks from every fight and the strong things only as finale promises.
2. **Should the finale's reward be a promise you see before you start,** or a surprise? I'd make it a promise.
3. **How much better should one arc of four be than four one-offs:** about twice, or about four times as in the table?
4. **What should losing an episode cost in a long arc:** nothing, a pause in the climb, or the finale's promise?
5. **Is five hours of play about right before the four-episode arc opens?**

## 7. For the EP

- Orb typed the words above to me directly at about 23:10 on 10 December. They are for `docs/ep/vision.md`.
- For Game Design: arc length as a choice from one to four with an unlock ladder; whether offers that climb with depth sit inside "no reward rolls" (they are picks of three from a seeded offer, as the character toy deals them); and the breadth and depth split of section 4.
- For Narrative: what a two-episode and a four-episode arc need beyond today's three.
- For Legal: only if Orb wants real odds on rewards.
- The toy shows three episodes to an arc. Letting it start arcs of one to four is a small change to its story and a larger one to its card column, and I have not made it.
