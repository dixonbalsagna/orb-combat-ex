# Story lengths and what they pay: a workshop page

**From Orb's stand-in, 10 December 2026; second cut the same night, after Game Design's and Narrative's first rulings.** Made with AI assistance. Nothing here is in the game, and every number is a first value, provisional until Orb confirms. It can be tried in the campaign toy: New story has a **Length** row, and Toy settings has **Story length**. The sums are in `prototype/campaign-toy/tools/arc-rewards.mjs`.

**Orb, 10 December:** "lets keep workshopping this, I really like this direction, I'd like wiggle room, like players might start off with single episode arcs, then progressively unlock the ability to choose to play through a longer multi-episode arc, which might reward players with significantly better bonuses than the same number of single episode arcs. maybe a four episode arc could be the maximum? I'd like to workshop this sort of thing against the distribution of awards of different rarities".

## 1. The idea

When you start a side story, you choose how long it runs. Longer stories open as you finish shorter ones, and they pay better for the same number of episodes.

| Length | What it is | About | Opens |
| :--- | :--- | :--- | :--- |
| **1 episode** | A one-off: five fights and it is over | 45 minutes | From the start |
| **2 episodes** | The villain's sign and first meeting, then their home | An hour and a half | After you finish 2 one-offs |
| **3 episodes** | A sign, a meeting, home. This is the arc the design has today | Two and a quarter hours | After you finish a story of two |
| **4 episodes** | A sign, the villain gets ahead, a side changes, home | Three hours | After you finish a story of three |

- **Finished means played to the end, won or lost** (Game Design). Losing never locks you out of longer stories.
- **The ladder belongs to the player, not the fighter.** A new fighter does not climb it again. The four-episode story opens after about five hours of play.
- **Four is the most.** Narrative's rule for filling four without padding: every episode has one job, the villain is fought twice and not four times, and no story piece is used twice in a story (`docs/narrative/arc-lengths.md`).
- The main story is Orb's to write, at whatever length Orb writes it. This choice is for side stories.

## 2. Rewards are looks, and never a roll

The game's standing rule is no purchases, no loot boxes and no reward rolls, and "rarity" means how showy a look is, never its odds. My first cut used percentages that climbed with each episode. Game Design ruled that out: a 1% chance of a showpiece is a roll, even when it is seeded.

**What replaced it is a fixed ladder of slots.** After every won fight you pick one of three looks. How showy each of the three is depends only on which episode of the story you are in, and you can see it coming. Chance chooses nothing but which looks fill the slots.

Four tiers: **Plain, Fine, Rare, Showpiece.**

| Episode of the story | After each fight, you pick from | After the last fight | At the episode's end |
| :--- | :--- | :--- | :--- |
| 1st | Plain, Plain, Fine | the same | Plain, Fine, Rare |
| 2nd | Plain, Fine, Fine | Fine, Fine, Rare | Fine, Fine, Rare |
| 3rd | Fine, Fine, Fine | Fine, Rare, Rare | Fine, Rare, Rare |
| 4th | Fine, Fine, Fine (the third fight: Fine, Rare, Rare) | Fine, Rare, Rare | Rare, Rare, Rare |

**The finale's promise,** shown on the length's card before you choose: nothing extra for one or two episodes, one Rare for three, a Showpiece for four. In the game the card would show the three actual looks on offer.

## 3. What that pays

If you win every fight and always take the showiest of the three:

| A story of | Fine | Rare | Showpiece | Rare or better |
| :--- | ---: | ---: | ---: | ---: |
| 1 episode | 5 | 1 | 0 | **1** |
| 2 episodes | 9 | 3 | 0 | **3** |
| 3 episodes | 13 | 6 | 0 | **6** |
| 4 episodes | 16 | 8 | 1 | **9** |

**The same four episodes, played four ways:**

| Four episodes as | Rare | Showpiece | Rare or better | Against four one-offs |
| :--- | ---: | ---: | ---: | ---: |
| Four one-offs | 4 | 0 | **4** | 1× |
| Two stories of two | 6 | 0 | **6** | 1.5× |
| A three and a one-off | 7 | 0 | **7** | 1.75× |
| One story of four | 8 | 1 | **9** | 2.25× |

So a four-episode story pays a little over twice the rares of four one-offs, and holds the only promised showpiece. My first cut had it at about four times, which punished a short evening. Game Design set it at about twice, and I think that is right.

**One-offs pay in breadth.** Each one-off on a new planet adds a stamp and an episode card to your album, and every fourth new planet finished gives a Showpiece pick. So a showpiece is never only behind a three-hour story.

**"Bonus" means looks.** A long story may bring your own fighter's next growth step a little sooner. It never takes a fighter further than one-offs can, so someone with 45 minutes an evening is never left with a weaker fighter.

## 4. Still mine to push

1. **Show the promise before the choice.** The toy's New story screen does: change the length and the card says what the finale promises and what opens it.
2. **A long story should risk something, but never the story.** A lost episode already airs as "to be continued". I'd pay the finale's promise only when the finale is won. That is question 2 below.
3. **The planet should feel the length.** In a four-episode story the damage from episode 1 is still there in episode 4. The globe already shows it, and it is the best reason for a long story that isn't a number.
4. **Tie the biggest look to the longest story.** The Showpiece a four-episode finale promises should be something seen at once in a fight: a transformation's look, not a badge.

## 5. Questions for Orb, one at a time

1. **Is "about twice as good" the right size of reward for a four-episode story,** or do you want it steeper?
2. **If you lose the finale, does it still pay its promise?** I'd say no: the story goes on, and the promise waits for a win.
3. **At the end of a one-off: a quiet closing moment, or a tease of what's next?** (Narrative's question. Their rule today is a quiet moment, because nothing follows.)
4. **On the "who's coming" card, is the villain named, or unseen until you meet them?** (Narrative's question.)
5. **Is five hours of play about right before the four-episode story opens?**

## 6. Where each part is ruled

- The ladder, the slots, what a bonus may be, and the size of the curve: Game Design, `docs/design/rulings-2026-12-10.md` (provisional).
- What a story of one, two and four needs to tell: Narrative, `docs/narrative/arc-lengths.md`.
- Real odds on rewards would need Orb's word and Legal's read. Nothing here uses them.
