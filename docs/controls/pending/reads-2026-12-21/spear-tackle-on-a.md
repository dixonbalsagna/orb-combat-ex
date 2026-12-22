# The spear tackle on A, checked against the layout (Controls, 2026-12-21)

On `docs/design/co-op-setups.md` section 5: held A, pointed at a flying enemy, is a spear tackle in Pile-On. Read from the layouts and the director on 8f7bffde2; nothing built or run for this page.

## Verdict
It fits. No new button and no new input bit (`contextHeld` is already in the record). It needs two rules the page doesn't have yet: **what a tap does,** and **which button "A" is.**

## Which button it is
It is the grab action (`context`), wherever the layout puts it.

| Layout | The grab |
| :--- | :--- |
| Arena pad (the default) | A |
| **Simple pad** | **LB** (A is dodge there, so the words must not say "A") |
| Keyboard | I, or V (swapped and shared p1), or comma (shared p2) |
| Touch | the context button; touch Simple has no carry, so no tackle (phones are parked) |

## What A already does, and whether the tackle gets in the way

| A today | Clash |
| :--- | :--- |
| Pile-On, a plain press: refused, "Not now" and a knock | None. It stays refused unless a flying body is pointed at |
| With guard held: the reversal, or the context deflect | None, if the tackle needs guard up to be off (as the grab does) |
| With the energy stance: lay a mine | None, same test |
| With the right trigger: an empty cell (`special`) | None |
| Duel, in reach: the catch; held, the carry | None |
| Duel, out of reach: the far band's taunt | None: a launched rival gives no taunt today (A there is an empty press), so that slot is free for the duel's follow-up tackle |
| While holding a charged blow | Refuse A. The charge wins; nothing drops it by accident |

## Under mashing: the one thing to decide
Taps fire on the press in this game. A tackle that fires on the press, with bodies flying all the time in Pile-On, would hand a masher of A a free tackle every 90 ticks (the lockout) while they press nothing else with care. A tackle that waits for a long hold before moving costs the short arcs their window.

**Proposed rule:**
1. **The press starts the flight at once,** toward the meeting point. No added delay.
2. **The grip closes on contact, never sooner than 10 ticks after the press** (the catch's tell), and only if A is still held then.
3. **Let go first and it is dropped:** the flight ends where it is, and the 90-tick grab lockout starts.
4. Carried: let go to end it, the stick choosing down (spike) or across, as section 5 has it.

A masher's first tap starts a short lunge and drops it; every tap for the next 90 ticks is refused with the knock. **A masher never lands a tackle.** A player who presses and holds gets it with no added lag on any arc longer than 10 ticks.

## What it costs
- A player who taps A at a flying enemy by habit gets a short lunge and 1.5 s with no grab.
- **Players who can't hold a button** (latched charge, charges off) need the tap to complete the tackle for them. That gives them back the lockout as the only limit on mashing. Accessibility's to weigh.
- Holding A and the stick together is a right-thumb and left-thumb job at once, which is comfortable on a pad and on the keyboard's I; no chord.

## Also for Game Design
- **"Pointed at" must mean the left stick within its 45 degrees of the body.** With the stick at rest, A stays refused, so a press never flies you somewhere you didn't ask.
- One press is one attempt: A is not buffered while the fighter is busy, as the grab isn't today.
