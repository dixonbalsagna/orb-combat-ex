# The throw's press: what gets it, what doesn't

Controls & Game Feel, 22 December 2026, for the first milestone (docs/ep/week-plan-2026-12-22.md). The throw is Game Design's (docs/design/rulings-2026-12-22.md section 4): the right stick toward, held to the top, on a rival standing within one body height of the ground. This page is about the press only. The check is `sim/input/test/throw_press_test.gd`.

## For Orb's page

> **To throw: beside someone standing, push the right stick toward them, keep it there until the pad thuds, then let go.**
> Keyboard: hold the arrow key toward them until the number on the stick stops climbing, then let go. (Two on one keyboard: hold B, or [ for player two, with the movement key toward them.)

The line is true once Encounter's switch is on. Today the same press sends them through the air.

## 1. The stick

| | Number | Where |
| :--- | :--- | :--- |
| How far to start | about 70% of the way out | `timing.json` `strike.deadzone` 0.25, `on` 0.6 |
| How far to keep it | anything over about half; under that is letting go | `strike.off` 0.35 |
| Which way counts as toward | within 45 degrees of level, above or below. At 46 it reads up or down | `SimStrikeRead.quadrant` |
| When the way is taken | one tick after the push passes 70%, then **locked** | `strike.settleQuick` 1 |
| How long | until the top stage: 0.47, 0.77, 1.5 and 2.0 s at tiers 1 to 4, at half power | `stick.json` `strikeStages.stageTicks`, count 2 to 6 |
| How they know | the pad pulses at each stage and **thuds** at the top; the stick's glyph shows the stage number (keyboard: the number only) | `switches.hapticStages`; UI `charge_stages` |
| What throws | **letting go.** Held for ever, nothing happens (2 ki a second at the top) | |

- **A slow push is fine.** The time counts from when it passes 70%.
- **A flick or a short hold is a blow,** not a throw: under 12 ticks the quick one, past that a charged one up to level 3. **One tick short of the top is no throw.**
- **After the lock the stick may wander,** round into down included. It is still a throw toward.
- **The one catch is the way in.** A thumb that hits the rim low (more than 45 degrees under) and then swings up is locked **down**. Pushing out as it swings up is fine. Whether that matters: section 7.
- "Toward" is the side they are on when the push lands. If they cross over during the hold, the throw still goes at them.

## 2. The presses beside it

| Press | Which wins |
| :--- | :--- |
| A tap of the stick (flick) | A quick blow. No throw |
| X or B tapped while the stick is held | The throw. The tap waits up to `strike.queueTicks` (20 ticks) for the stick to rest, then is dropped |
| LB or LT pressed while the stick is held | The guard or dodge: the charge is dropped, no throw |
| RB held, then the stick | The beam |
| RT held, or LB and RB held | The stick does nothing |
| **B held, then the stick** | **B wins.** The stick starting lets B go: a part charge lands as B's blow, a full one sends as B would, and the stick's press is refused as late. No throw |
| LB or LT already held, then the stick | The throw still comes |
| Stick diagonals | Under 45 degrees from level is toward (or away), over it is up or down. There is no 45-degree throw. Beam aim has 32 steps, on RB only |
| B held, left stick toward | B's own long send, as before. The right stick isn't in it |

## 3. Keyboard

- **One player:** the arrow toward them, held. No half push, no dead zone.
- **Two keys at once that make a diagonal read up or down,** not toward. Toward first and down added later stays toward.
- **Two players on one keyboard:** the strike key with the movement key toward them. **The strike key alone also counts as toward,** so holding it to the top with no direction throws too.

## 4. By accident?

- A resting thumb and stick drift can't: it takes 70% of the travel to start.
- A flick, a mash or a short hold can't: it takes the whole hold and a release.
- Two that can: at tier 1 the top is only 0.47 s, so a slow "heavy" hold toward throws; and on a shared keyboard the strike key held with nothing else does.

## 5. For Encounter's switch

**The press needs no new number.** Read it as `_fullSend` already does: direction toward, held to the top (`top`). Do not add a second press, a longer hold or a narrower angle.

| In `stick.json` `fullSend` | Value | Whose |
| :--- | :--- | :--- |
| the switch | off | Encounter |
| the throw's angle | 20 degrees | Game Design |
| "standing" | `airBh` 1.0, already there | Game Design |

**Judge "standing" at the release,** or count it if the rival was standing at either the release or the contact. The player sees them standing when they let go, and a blow can take a few ticks to land.

## 6. What the check does

**22 December, main: 103 checks, 0 failed, in main's state and in Orb's: 46 shapes thrown, 51 not,** every one as this page says. The pad's thud comes one tick after the top is due at most.

It feeds shapes through the input hub into a duel on the arena, with the rival standing and doing nothing, both facings. A shape is **thrown** when Encounter's `stick_full_send` cue says toward. It says nothing about where the body goes, so it holds before and after the switch. The shapes are made by hand. **No real thumb is recorded;** a recorded one can be fed in with `--shapes=`.

## 7. Does a player notice the low rim?

**At tiers 3 and 4, yes. At tiers 1 and 2 on open level ground, hardly.** A press that locks down also drives a standing rival along the ground today, but it is not the same send (read in the code and data, not watched). It leaves at 25 degrees from level where the throw is ruled at 20 degrees from the ground: on level ground the trench is about 6% shorter, on Combat's figures, and up a slope of 15 degrees it can bounce. It never goes into a building. And at tiers 3 and 4, from 30 s into a match and then once in every 30 s for each fighter, it is nearly always the **crater slam** instead: straight down, no skid. That a player will see. Game Design has also ruled that down on a standing rival is to become the straight pound every time, once the throw has been judged; from that day it is a trap at every tier. The cure then is a small change to the stick's read, not to the press: let toward reach about 55 degrees under level (45 above, as now). It costs no time on any press; down and toward together on a keyboard would then read toward. I would make it with the pound, not before.

## 8. Which moments leave a rival standing that long?

**At tiers 3 and 4, none; so the hold is started before they stand.** At half power the hold is 0.47, 0.77, 1.5 and 2.0 s at tiers 1 to 4. The moments a rival can't answer, from the data (not timed in play): a broken guard staggers for 0.2 s (the daze, 0.67 s, is switched off), a perfect block for 0.33 s, a knock-down lasts 0.75 s and only 0.35 s after a skid, and a buried rival is down about 1.35 s. So tier 1 fits inside a knock-down, tiers 1 and 2 inside a burial, and **tiers 3 and 4 inside nothing.** But the count runs from the push, and only the thrower's own state holds it back. Beside a rival who is **down or staggered** it starts at once and goes on counting as they get up: push, wait for the thud, let go when they are up. **Not while they are still flying:** after your own send, out of arm's reach, the press is refused at once; close by, it waits 0.6 s for them and then lapses, so push no more than 0.6 s before they land. A thrower who is stunned keeps the press, and the count starts when they are free. Once they are up, the hold takes a lot to break: from 0.2 s a light doesn't stop it and from 0.47 s a medium doesn't either; a heavy, a beam or a grab does, and a dodge makes it miss and leaves the thrower open for 0.33 s. **For Game Design:** a rival lying down is within one body height of the ground, so by the rule as written, letting go before they are up still counts as standing. From further off the press has to close in first, and I have not checked that a full hold still lands then.
