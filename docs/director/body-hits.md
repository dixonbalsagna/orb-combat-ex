# Bodies hit bodies: who, how many, and what each does next

Encounter, 26 December 2026. Fitted to Simulation's approved contact ([body-hit-contact.md](../architecture/body-hit-contact.md)). The rule is Game Design's (`docs/design/rulings-2026-12-19.md` §9.7), and the numbers are Combat's ([body-hit-numbers.md](../combat/body-hit-numbers.md)). The counts are in [runs/6f1d5de2/body-hits](runs/6f1d5de2/body-hits/README.md).

## Today
**A sent enemy flies straight through the others.** Of 100 hard sends (finishes, slams and heavy launches), 27 to 36 touch a standing enemy at speed, and 4 to 5 touch two or more. A finish usually gets there at about 2,100 units a second, or 28 body heights (bh).

## My side
Four calls in `DirBodyHits`, all through `SimDir`, in this order:
- **`square(mover, target, line) -> float`:** how square the touch is, 1 head on and 0 a bare graze. The sent body's loss is Simulation's sum times this.
- **`bodyHit(S, mover, target, push, line) -> bool`:** is it a hit, and if so, what the struck body does. `push` runs along the sent body's way and is what a square touch would give. `line` is from its centre to the struck one's, at the touch.
- **`leastSpeed(S, mover) -> float`:** asked after a yes. The loss never takes the sent body under this speed. It's 0 for most sends.
- **`sender(mover) -> int`:** the player who sent it, or -1, for the event.

**Yes, it's a hit,** when all of these hold:
- **The target is an enemy in the fight:** arriving, waiting, winding up, just swung or reeling. Or it's beaten and still in the air.
- **It closes at 900 a second or more,** 12 body heights (bh). That's Game Design's speed for bowling (`docs/design/the-open-hand.md` §5). A body ploughing along the ground needs only 300, because its slide is slow on purpose.
- **For a body on the ground, the target is under 1 bh up** (`docs/design/the-throw-in-pile-on.md` §3).

**No** for a player, a beaten body lying on the ground, or one a slam or finish is already meant for.

**The most hits a flight: no limit.** It goes on until its speed runs out (Orb, 13 November). Each body is hit once a flight.

## A send into a building
**It hits whoever is in the way, and it still gets there** (EP, 26 December). It's slowed like any other send, but never below what it needs to reach that building and do to it what was planned. `leastSpeed` works that out from World's own flight forecast.

- **In the check, 59 of 60 such sends still arrive and do the same thing,** 19 of them into a roof. With no least speed it's 26 of 60.
- **Half of them need to keep 0.63 of their speed or more.** The hit alone would leave 0.4.
- **A send into a mountainside loses nothing,** because there's no forecast for one yet. It still hits people.
- **Working that out takes 1.3 ms on the development machine** (the middle one of 74; 3.1 at the most), once for each such hit.

## What the struck body does
"Given" is the speed the touch gives it: the push times how square it is.

| It has | It's given | What it does |
| :-- | :-- | :-- |
| No toughness left | Any speed | **Breaks open and flies off at that speed,** and can hit others. It counts for the player who sent the first body. Hit by a body on the ground, it pops up instead, at 75°, open to a juggle |
| Toughness left | Under 5 bh a second | **Is pushed** a little. If it had started a swing, it stays put and the swing still comes |
| Toughness left | 5 or more | **Reels** and slides 0.7 to 2 bh. Its swing is off |
| Already beaten, in the air | Any speed | **Is sent on,** its own speed and the push together, up to 2,500. Not one of its six blows |

- **Next park: 12 or more knocks it off its feet.** It flies, lies for 30 ticks, gets up and comes back. Until then it reels.
- **It leaves along the line between the two centres,** up to 30° off the sent one's way. One standing on the ground leaves at least 20° up.
- **One still arriving** is hurt and comes on, as from a shot.
- **A big one's guard doesn't help it,** as with a charged shot.

## The rows
One file, `data/fight/bodyhit.json`, off in main.

| Row | Value | Who reads it |
| :-- | :-- | :-- |
| `enabled` | false | Simulation |
| `touch` | 60 units between the centres | Simulation |
| `weight` | small and fast enemies 1, big 2, fighters 1 | Simulation |
| `bounce` | 0.2 | Simulation |
| `most` | 3,000 (40 bh). The closing speed counts up to here | Simulation |
| `least` | 900 in the air, 300 on the ground | Simulation the 300, I both |
| `worthPerBh`, `worthMax` | 0.5 toughness for each bh a second given, 12 at most | Encounter |
| `skid` | 6 toughness whatever the speed; under 1 bh up; pops at 75° | Encounter |
| `reelFrom`, `turnDeg`, `riseDeg`, `slide`, `airCap` | 375 (5 bh); 30°; 20°; 16 ticks from at most 15 bh; 2,500 | Encounter |

**The 6 on the ground is Game Design's,** not Combat's. By speed, one starting its slide would take 4 to 6 and a slow one about 1.

## What Simulation's side needs to know
1. **Hold the bodies, not their numbers.** One that breaks open moves to a flight slot in the middle of the pass, and its old number is an empty place by the next touch.
2. **Mark a target as struck only on a yes.** A no for being too slow or too high can become a yes later in the same flight.
3. **Mark the sender's body on the struck one,** or the two can hit each other again.
4. **Ask all four before slowing the sent body,** and `square` before `bodyHit`, which changes the struck one's speed. Slow the sent body along its own way and don't turn it, or it misses its building.
5. **A body that was placed, not flown, hits nobody.** Compare its move this tick with its own speed.
6. **A slam, or a body on a planned curve, hits others and loses no speed.**
7. **The file above is the one file.** Its switch is the only switch.

## Still open
**It will usually be one enemy.** At equal weights the sent body keeps 0.4 of its speed after a square hit, so a second hit needs a very fast send or a graze. The struck one flying on is the likelier second hit.

## Checks
`sim/director/tools/body_hit_check.gd` stages each kind of touch. Simulation has the whole flights, the rewinds, and "off is the same match". When both are in, I'd count whole runs: 95 in 100 sends into a building arrive, none passes through anyone in the fight, no player is struck, and knock-outs from body hits stay under 20 in 100.
