# Game speed: which part is too fast, and one switch to feel the difference

Combat, 21 December 2026, for Part D of Game Design's `docs/design/co-op-setups.md` (§18). *Measured* means counted, step by step, from a real match or a run. 60 steps is a second; 1 bh is a body height. The parked change is `pending/game-speed/`.

**Orb, 21 December:** "the game could still use some tuning on the speed, still very fast paced, I would want to tune the current game speed to be perfect before considering slow motion".

## 1. The answer

- **Slow the enemies' attacks. Leave the flying alone.**
- **The reason:** in Pile-On an enemy shows its attack for 0.23 s before it lands. That's about the time it takes just to notice something, before any press. So most of what comes at you can't be answered, only survived.
- **The switch:** one choice on the match set-up page, **today's attacks or slower ones**. The host picks, and both PCs play it. Slower means about a third fewer attacks at you, each shown for 0.43 s.
- **What it buys:** a player who tries to answer every attack is hit by about 1 in 12 instead of 1 in 3. A player who answers nothing loses about the same health as today.
- **It's Pile-On only.** I found nothing in a duel that these numbers would fix (§6).

## 2. Which part of fast

*Measured* from the one long two-player match we have on record, a 9½-minute Pile-On on the 20 December build. It plays back exactly, so these are the players' own hands. The two columns are the two players.

| | One player | The other | Verdict |
| :--- | ---: | ---: | :--- |
| **Attacks started at them, a minute** | 34 | 47 | **Too many to read** |
| **How long an attack shows before it lands** (the middle one) | 0.23 s | 0.23 s | **Too short to answer** |
| **... shown for under a third of a second** | 81% | 84% | |
| **Attacks they dodged, blocked or guarded** | 3% | 6% | About what luck would give |
| Time flying or lunging faster than 20 bh a second | 18% | 11% | Fine |
| Flying flat out, first power level | 47 bh/s | 47 bh/s | Fine: Orb picked it |
| Their own press to their blow landing | 0.12 s | 0.12 s | Fine: this is the snap |

- **Flying.** In November Orb said 3,500 "felt a lot more manageable than the default", and it's still 3,500. Most long flights in the match go **away from or across** the nearest enemy, on purpose. Of the 29 aimed at someone, about a third flew past them.
- **Your own blows.** Quick from press to hit is what makes the brawl feel good. Slowing it would feel like lag.
- **Hit-stop.** Pile-On has none for the whole fight. Orb called it "imperceptible" in November, so it isn't the lever.

### The two players' paces are different

| | One player | The other |
| :--- | ---: | ---: |
| Button presses a second | 2.8 | 2.2 |
| Own changes of target, a minute | 40 | 14 |
| Lunges a minute | 55 | 40 |
| Blows taken, a minute | 11 | 21 |

One keeps moving and switching enemies, and is hit half as often. The other holds their ground more, and takes twice as many blows. **The slower attacks should help the second player most,** and they don't slow the first one's own hands at all.

## 3. Part of it is already calmer

Orb's words came before the newest copy was built. I played the same recorded hands on the 20 December build and on main:

| | 20 December build | Main now |
| :--- | ---: | ---: |
| Enemies falling in the picture, a minute | 121 | 29 |
| Your target changed for you, a minute | 39 and 45 | 29 and 15 |
| Speed of a body that's been hit, the middle one | 21 and 20 bh/s | 5 and 3 bh/s |
| **Attacks started at you, a minute** | 46 and 50 | **63 and 72** |

So the flicker of bodies and targets has gone down a lot. **The attacks went up,** most likely because enemies now last longer, so more of them are there to swing. That's the part left to fix.

## 4. The change: what each number does to feel

`pace.sets.slower` in `data/fight/horde.json`. A match without it plays today's numbers, to the bit.

| Number | Today | Slower | What you feel |
| :--- | :--- | :--- | :--- |
| Rest between one enemy's attack and the next in its turn (easy, medium, hard) | 170, 125, 68 steps | **300, 220, 140** | Fewer attacks at once. You can look at one enemy at a time |
| How long an attack shows: small, big, fast enemy | 14, 18, 12 steps | **26, 32, 24** | Time to see it and dodge, block or hit first |
| The least it shows from behind | 20 steps | **30** | The same, for the ones you have to turn round for |
| What a landed attack costs | 2, 4, 2 | **4, 8, 4** | Each one matters. Ignoring them costs about what it does today |

**Why the damage doubles.** Without it the slower set is also an easier game, and Orb would be comparing two things at once. Doubled, a player who answers nothing loses about as much as today, and a player who answers is rewarded. It's a balance number, so it's Game Design's to confirm.

**The enemies' poses need no change to run.** Their wind-up is already stretched to fit however long the attack shows (`data/anim/horde.json` `_wind`).

## 5. What the runs say

*Run on the finished switch, with Orb's settings, on medium, three matches a column. An earlier trial of the same numbers gave nearly the same results.*

**The players' own recorded hands.** They press what they pressed that night, so they show how much comes at you, not how much better you'd do.

| A minute, one player / the other | Today | Slower |
| :--- | ---: | ---: |
| **Attacks started at them** | 63 / 72 | **42 / 47** |
| Attacks that landed on them | 27 / 38 | 14 / 19 |
| Attacks that broke off before landing, often because the enemy was hit first | 27% / 21% | 41% / 32% |
| Their own blows landing, a second | 1.2 / 1.5 | 1.3 / 1.6 |
| Health left when the run ends | 1,485 / 1,390 | 1,478 / 1,421 |

**A stand-in that answers every attack 0.3 seconds after it shows.** This is where a longer warning counts.

| One player's seat / the other's | Today | Slower |
| :--- | ---: | ---: |
| **Attacks that still land** | 29% / 36% | **7% / 9%** |
| **Attacks dodged, blocked or guarded** | 25% / 25% | **52% / 57%** |
| Blows taken, a minute | 16 / 27 | 3 / 5 |

Health comes out about even in the first table because each slower hit costs double.

0.3 seconds is quick for a person in a crowd. Today even that isn't enough for about a third of the attacks.

## 6. Left alone, and the next lever if it's still too fast

- **The duel.** I played the same hands in a duel and tried a longer rest between exchanges and the softer launch curve (`data/fight/flight.json`). The rest changed nothing you could notice. The curve took the middle speed of a launched body from 17 to 14 bh/s. Neither is worth a switch yet. Those hands were recorded in Pile-On, so this is the weakest read on the page.
- **If the slower attacks aren't enough,** the next number is **flying flat out**, as Game Design ruled on 14 December. Then the enemies' arrivals, the most common fast body on screen now.
- **No slow motion,** as Orb asked.

## 7. What this doesn't show

- **Recorded hands can't react.** They press what they pressed that night. So a longer warning only shows its worth in the "answers every attack" rows, and that player is better than anyone real.
- **One evening, one planet size, two people.**
- **Quiet moments barely change.** The share of the match with nobody attacking you goes from 16% to 19% for one player and from 6% to 10% for the other. Attacks come slower, but someone is still nearly always coming. If Orb wants real pauses, that's the waves' timing, not this switch.

## 8. What it doesn't touch

The rally, rush and pass answers in `co-op-pass-and-rally.md` stand as they are. They rest on flight speed, launch speed and the hang, and this set changes none of them.
