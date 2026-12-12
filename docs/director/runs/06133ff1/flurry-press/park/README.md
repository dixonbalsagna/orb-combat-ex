# flurry-press: the flurry rule counts between presses

Encounter, 2026-12-12, for the EP. Game Design's ruling: [rulings-2026-12-11.md](../../../design/rulings-2026-12-11.md), section 10.

**The fault:** Pile-On's flurry rule halves a light that follows the last one within 12 ticks, and it counted between landings. A lunge lands the first light late, so the next light lands right behind it. A steady 4 presses a second had its second light on a bruiser or speedster halved, as if the player were mashing.

**Now:** it counts between the two presses. The window (12), the worth (0.5), the enemy kinds and the rule for the other player's lights are unchanged.

Cut on `06133ff1b`; applies on `9099526d9`. Records: [gates.txt](../../runs/06133ff1/flurry-press/gates.txt), [faults.py](../../runs/06133ff1/flurry-press/faults.py), [reading.txt](../../runs/06133ff1/flurry-press/reading.txt).

| Patch | Owner | What |
|---|---|---|
| `flurry-press.patch` | Encounter | `sim/director/horde.gd`, and `horde_check.gd` |
| `grant-simulation-note.patch` | **Simulation (a grant)** | `data/fight/horde.json`: the `_flurry` note says presses, not landings. Words only, no value |
| `grant-tools-note.patch` | **Tools (a grant)** | `fight-horde.schema.json`: the same words |

The grants only keep the words true. The rule works without them.

## What counts as the press

- **A light** counts from the tick the game takes the press. A hold-to-go light counts from when the hold began.
- **A bolt** counts from when it lands, as ruled. One landing within 12 ticks of a light's press, before or after, is inside the window.
- **A press kept during a lunge** counts from when it was pressed.
- **Several presses during one lunge:** the game keeps one press, and each new one takes its place. So a blow keeps its first press and its last. The gap counted runs **from the last light's last press to this light's first press**, which is the pause the player really left. With only one of the two, a masher gets one whole light after a long lunge (from 15 body heights: 1, 0.5, 1 or 1, 1, 0.5).
- **A light that misses or is spoiled** leaves nothing on the enemy, as before.

## New state

Four whole numbers for each player, and only when they press a light in Pile-On: `P_F`, `P_L` (the light on its way: first and last press) and `P_KF`, `P_KL` (the one kept behind it). They sit in the director's own list for a fighter (`act.dirI`), at 16 to 19 past the target's block, above every number in use. The enemy's two numbers (14 and 15) keep their place and now hold a press tick.

- **Rollback:** that list is already copied and hashed, so `sim/core` needs no change. Taken back to the middle of a lunge, the same lights land and the hash matches. With the four wiped, the second light is halved, so they are needed.
- **Hash:** any Pile-On in which a player presses a light gets a new hash. One-on-one doesn't: the golden, made again, is byte for byte main's.

## The rows (horde_check, T23)

288 on main's data and 289 in Orb's state, 0 failed.

| Row | Result |
|---|---|
| X every 15 ticks, from 2, 3, 8 and 15 body heights, on a bruiser and a speedster, `grab_charge` off and on (16 scenes) | Every light whole |
| X every 10 ticks, the same 16 | First whole, every one after it half |
| **Control: today's rule**, the same 16 | The steady player's second light is half in all 16 |
| A press kept during a lunge from 8 body heights | 12 ticks after the first: half. 13: whole. Both land on the same ticks |
| A rollback in the middle of a lunge | As above |
| One masher, a whole run | 219 of 501 lights half, each matching a count made from the pad's presses |
| Two players, X every 15 each, 7 apart, a whole run | 520 lights, 0 half (it was 50 with today's rule) |

**Each fault put back fails:** today's rule (5 rows), first press only (2), last press only (2), one list for both players (2).

Two other rows needed a hand:
- **T15 and T16 state** count a player's numbers, so they now turn the flurry off, and T15 checks its size as well.
- **T22's control** used two seeds where an enemy happened to land on one exact tick. In Orb's state the new timing moved that, so it found nothing. It now takes seeds until it finds one (up to 8), and the rule plays the same seeds. What it asserts is unchanged.

## The other checks, with the patch

All pass: `parity.gd`, the Pile-On rollback between two players (637 rollbacks), one player left up, the jump row, bodies, fall flight, Audio's and VFX's checks, and Animation's (12,070). Determinism lint, ratchet (334) and the data validator pass.

## The read

QA's newest Pile-On script in Orb's state: Medium, one player, 6 runs each, the same seeds. "Before" is main at `06133ff1b`.

| Pad | Halves a run | Time | Body lost |
|---|---|---|---|
| Light only (4 a second) | 122 → **0** | 8:42 → 8:08 | 55% → 50% |
| Mixed (4 a second) | 44 → **0** | 7:29 → **7:16** | 42% → 39% |
| Mash (6 a second) | 755 → 856 | 6:20 → 6:29 | 52% → 55% |

Every run cleared, no downs.
- **The masher is still worse off than the mixed pad:** it loses more and clears 11% faster (limit 20%). It was 15%.
- **For Game Design:** the mixed pad alone now takes 7:16. The aim is 7:30 to 8:00; section 9 accepted 7:27. It is still inside 6 to 9 minutes.

## For QA's re-read

The light-only and mixed pads should read 0 halves. One or more is a fault in this rule.
