# Grown fighters: the build budget and the dismiss (Game Design, 2026-11-30; techniques and Combat's prices added the same day)

For the stand-in's character toy (directive item 7, outline sections 3 and 4) and, later, the game. Every number here is a placeholder; **(G)** marks a guess with no reading behind it.

## The budget rule

- **One budget a build track.** Each part and technique has a price from 1 to 5, and a track's prices add up inside its budget. The sheet shows one bar a track. **Looks have no budget** (a look never changes a fight, look spec section 13), and **neither does the transformation level**, which is the ladder and its gate.
- **Why one a track, not one pool:** a shared pool would let a player pour everything into one grab. Per track, every move stays bounded, and the director keeps a varied kit to choose from (pillar 2).
- **On top of the bands, not instead.** Every part still sits inside its band (E81; section 13's validator). The budget only limits how many strong parts stack in one track. The validator checks each track's sum the way it checks the steps' sum.
- **A swap gives back the old part's price.** A wildcard card that changes two things counts each change against its own track.

| Price | A part or technique that is | For example (`docs/combat/character-toy-lists.md`) |
| ---: | :--- | :--- |
| 1 | the plain part, or one tune step inside its band | collar catch, clinch, across, the spark mine |
| 2 | a variant of the plain part | low snatch, sky toss, the blast mine |
| 3 | a change to what the move does | barrel hold (core wear), heavy charge |
| 4 | a second effect, a reach the move didn't have, or a new slot | tether, ankle wheel, seeker, chain |
| 5 | a change of the move's job | none on the list yet; keep 5 rare |

- **A stiff trade-off takes a step off:** scatter, twin mines and guard crack are 2, not 3.
- **A grab is its three parts added up,** so a grab runs from 3 to 11.
- **Frames and generated parts aren't on Combat's list.** A signature or finisher frame counts 3, and all frames are alike, so a frame swap is free on the bar. Locking a generated part costs 1; re-rolling one is free (G).
- **These steps are the rule.** Combat's list sets each part's number on them.

| Track | Budget (G) | The base fighter spends (G) | Room |
| :--- | ---: | ---: | ---: |
| Fighting style (and size, below) | 10 | 4 | 6 |
| Grabs (one plain grab to start; a new grab is a card at 3, at most three) | 14 | 3 | 11 |
| Special energy attack (a base and up to three techniques) | 10 | 1, the spark mine | 9 |
| Signature (a frame, and locks) | 8 | 3 | 5 |
| Energy finisher | 6 | 3 | 3 |
| Melee finisher | 6 | 3 | 3 |

That's 37 points of room. At about six takes a run averaging 3 points, a first run fills about half of it (G). The fighter is still growing on the second and third runs, and swaps keep the venues worth a stop after that.

## Techniques on one move

- **They stack.** The special energy attack is one base with up to three techniques. Seeker plus scatter is a homing mine that breaks into small blasts when it goes off.
- **Price: the plain sum,** with nothing extra for stacking. The budget is the limit. Spark mine, seeker, heavy charge and scatter come to 1 + 4 + 3 + 2 = 10, the whole budget. Orb's three mine wishes fit on one mine, and nothing else does.
- **Limit: three techniques a move,** each once.
- **Some don't share a move (G, Combat to confirm):**
  - One way of moving: seeker, ground runner or hanging mine.
  - One way of multiplying: scatter, chain or twin mines. Every blast still counts toward the shared flare count, and a screen of small blasts stops reading.
- **Trade-offs stack too.** Damage factors multiply. The total on an open fighter stays between 0.5 and 1.5 of the base's, and arming never takes more than twice the base's time (G for both). A card that would break either isn't offered. For example, low glow, wide trip and chain come to 0.42, so the third of them isn't offered.
- **Grabs don't stack.** Each grab has one catch, one hold and one release. More grabs means more slots.

## Size, on the transformation ladder

- **What's bought:** how big the fighter's last form gets, in steps of 0.05. The choices are no step (1.0 throughout), 1.05, 1.10 or 1.15. **Amended 2026-12-01 for Orb's diminishing returns:** the steps are now 1.086, 1.129 and 1.150, each adding half what the one before did, and step *k* needs level *k*'s size branch (`character-toy-campaign-numbers.md` §3). The table's shape is fixed: form 1 is 1.0, and each rise is half the one before, so the last form reaches the top (`docs/sim/size-feasibility.md`, `docs/animation/size-scale-note.md`). The player never picks a form's own number.
- **Price: 1 a step (G),** a tune on the scale, so the full 1.15 costs 3. The trade-off comes with it: reach grows, and so does the area that shots and beams hit.
- **Home: the fighting style track,** since reach by hand and in a grab is what size buys. Style's budget rises from 8 to 10 (G) so the full size and two style changes fit. Size competes with the leanings rather than coming free.
- **Offered only once the ladder's level 1 is open, at the dojo.** Form 1 is always 1.0, so a step does nothing before the first transformation. Size is never in the laboratory's wildcard or the boss reward: the dojo owns the ladder and what grows with it (confirmed for the toy, 2026-11-30).
- **If being bigger reads as a net loss in QA,** Simulation's lever comes before any price change: hit areas follow size at half rate.

## Combat's prices against this page

- **They fit the steps** as worded above, and no part is a 5, which is right.
- **The ankle swing (10) didn't fit the old grab budget of 10,** which assumed about 2.5 a grab. Now the fighter starts with one plain grab and the budget is 14.
  - The ankle swing takes three cards: low snatch +1, ankle wheel +3, building send +3.
  - With a plain second grab it comes to 13 of 14. With the bearhug as the second it's 15, one over, carried strained.
  - All three of Orb's grabs (19) don't fit, so a player keeps two. Orb described them as three players' grabs, and keeping two is the budget doing its job.
- **Order:** the wheel card is offered only on a grab that has the low snatch or the dive catch, and the building send only after the wheel (Combat's rules).
- **Mines:** Orb's three come to 5, 5 and 3 alone, and all three on one spark mine is 10. On the blast mine it's 11, one over, carried strained. Budgets don't grow in the toy. Whether they grow across playthroughs waits on Orb's open question 1 (does a grown fighter go into versus as they are).

## When an offer costs more than the room left

- **Never hidden.** The card still shows, with "over by 2" in words, and previews like any other card.
- **Take it, then make room.** The player drops parts from that track until it fits. Dropped parts go to the fighter's **shelf**, and between fights any shelf part can be swapped back in, inside the budget. Nothing earned is lost.
- **Or carry it strained:** up to 2 points over (G). Each point over makes that track's moves cost 10% more energy (G), and the sheet says so in one line ("Grabs: 1 over, they cost a little more energy"). Past 2 over, the player must make room. This is the soft cost, in place of a hard stop.
- **In the toy:** the make-room step, the strain line on the sheet, and the shelf as a list.

## What a dismiss costs in the game

- **The first dismiss at a venue is free:** three new cards.
- **Each further dismiss shows one card fewer:** two, then one. At one card there's no more dismiss: take it or walk on. A dismissed card never comes back at that venue.
- **A dismiss never costs a transformation.** While the ladder's next level is open, every dojo set holds it, after a dismiss too (run mode's rule for forms, `run-mode.md` §1.4).
- **Walk on with nothing, and the next venue shows four cards (G).** That rewards holding out, as the temptation's walk-on does.
- **Why:** with free dismisses a player fishes until the best card turns up, and the pick stops being a choice. A hard limit is a cap, and Orb's rule prefers soft costs. Narrowing costs choice, never health, lives or wounds.
- **In the toy:** free and counted, as the directive says. The count is the test. If Orb often dismisses three times at one venue, the narrowing is too tight.

**Guesses, all of them:**
- every budget and base spend;
- a frame at 3 and a lock at 1;
- a size step at 1, and style's budget of 10;
- the 2-point strain and its 10%;
- the four cards after walking on;
- the take-rate sums;
- which techniques can't share a move, and the 0.5 to 1.5 and twice-the-arming bounds.

**Rules, not guesses:**
- one budget a track;
- the 1-to-5 steps, with a step off for a stiff trade-off;
- swaps give back;
- techniques stack at their plain sum, three a move;
- an offer is never hidden;
- make room or carry it strained;
- the narrowing dismiss.
