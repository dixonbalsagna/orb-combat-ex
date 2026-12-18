# The building tip waits for the knocked body's landing

Encounter, 17 December. Game Design's note on section 2.1 ([rulings-2026-12-15.md](../../../design/rulings-2026-12-15.md), 74df412b5): a send aimed at a building off the course tips the course toward that building when the sent body's flight ends, so the body strikes the building first. The 3 s between tips counts from that turn.

## Why

The first whole check in Orb's state with the tips on (tips-ready's, now [runs/53a89648/tips-ready/park](../../runs/53a89648/tips-ready/park/)) failed T6: a body knocked at a building missed it. T6 alone in Orb's state:

| Tips | Building sends | Struck |
| :--- | :--- | :--- |
| On, eased | 1 | 0 |
| On, the blow's start | 1 | 0 |
| Off | 3 | 3 |

The tip turned the course toward the building at the blow, while the body was still flying. On every turning tick the buildings' places on the course are recomputed from their points on the planet, so the building moved off the line the flight was aimed along.

## The change

- **At the blow,** a send at a building off the course (3° or more off) no longer turns anything. The tip waits, one at a time, holding the building, the sent body's slot and the seat that sent it.
- **If the body is carried** into a flight slot (the fall flight), the wait follows it to its new slot.
- **When that body lands** (just before it goes away), the tip turns toward the building by its usual rules: up to 8°, and the gap, the score and the partner's sweep limit all apply. The gap is counted from this turn.
- **While a building tip waits,** no other send tips the course, so nothing turns under the flight.
- Sends that don't aim at a building off the course tip at the blow as before.
- **Where it's kept:** three slots after the shown list (30 to 32, the block 33 while the lens or the tips are on). Nothing is written with both off, so main's replays and hashes don't change.

| File | What |
| :--- | :--- |
| `sim/director/swing.gd` | `atFell` waits on a building send; `tipLanded` turns it; `_tipGo` is the turn itself, as before; `_buildingTurn` |
| `sim/director/horde.gd` | the three slots, `tipWaiting`, `setTipWait`, `tipCarried` (both carry calls), and the landing's call |
| `sim/director/tools/horde_check.gd` | T31's building row (below) and a T6 row with the tips on |

`building-tip-wait.patch` is all mine. It applies on 670a3fc52 (today's main, with the lens lever landed).

## The rows

- **T31 (section 2.1's note):** a send at a building off the course doesn't turn at the blow but waits; another send meanwhile doesn't tip; at the landing it tips toward the building, up to 8°.
- **T31:** the gap counts from that turn. A send right after it is refused for the gap.
- **T6 with the tips on:** every body knocked at a building strikes it. The course tips toward the building after the landing, never before the strike.

## The tips' trial row

It's in [tips-ready/trial-row](../tips-ready/trial-row/), held for this fix. It's re-cut to apply on main alone, since the lens row stays out of Orb's copy (Game Design, section 9.2). The row's line now says a building turn waits for the landing.

## Checks

One Godot job at a time, below-normal priority.

- **On 670a3fc52 with this fix (T6, T23, T30, T31, T32, T33):**
  - Main's state: 56 checks, 0 failed. Three bodies were knocked at a building, and all 3 struck it.
  - Orb's state, with the tips and the lens on: 58 checks, 0 failed. 2 of 2 struck. The course tipped toward the building after 1 of the 2 sends, at the landing, and never before the strike.
  - T31: the building send waits, and another send meanwhile doesn't tip. The tip turns 8° at the landing, and the gap counts from that turn.
  - Determinism passes in Orb's state.
- **Orb's copy as it would be, with the tips on and the lens off (670a3fc52, this fix and the tips row cut alone):**
  - The whole check: 386 checks, 0 failed. T6 struck 2 of 2, and the course tipped toward the building after 1 of them, at the landing, never before the strike.
  - T30's spread: at most 8 in any 30°, 43% one way.
  - The rollback trial makes 120 comparisons with 0 failures, and its line lists `pile_on_tips` as Pile-On only.
  - Determinism passes.
- **The full check on f06369b88 in Orb's state, with the tips and the lens on but without the lever:** 384 checks, 1 failed. The one failure was T30's spread, which the lever fixes and is now on main. T6's tips row and T31 passed.
  - Determinism passes.
  - The rollback trial makes 120 comparisons with 0 failures in both states.
  - The desync check: 5 runs, 11 checkpoints matched.
  - Cross-process replays keep main's hashes (Hard 0ab1a7d5f766bc8e, Easy 030aadec406b8a81, Medium 94504f7cc412c89e).
- **Data job:** all 37 steps pass on 670a3fc52 with this fix and both trial rows.
