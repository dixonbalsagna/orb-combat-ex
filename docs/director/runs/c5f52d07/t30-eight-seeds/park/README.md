# CI fix: T30's batch over the 8 view seeds, the side line over the free rests

Encounter, 18 December. CI's Orb-state horde check on 65c1ef57e failed one row: T30's side line, 29% one way over 21 swings (neither side may take over 65%). Game Design's rulings-2026-12-18.md section 10 and its addendum (e81c598cf, c5f52d074).

## What tipped it

The bisect: T30 alone on 65c1ef57e in Orb's state, one row off at a time. The ground rows are look only (`NOT_SIM`), so they can't move it.

| Rows on | One way |
| :--- | :--- |
| All | 29%: fails |
| All but down_grace | 29%: fails, the same swings |
| All but plain_fight | 48% |
| Neither | 48% |

plain_fight moves the fights (every launch scores alike), so seeds 7 and 23's swings change side. Seed 11's are the same either way.

Over 21 swings a fair coin fails the 65% line about 1 time in 5. Over the 8 view seeds (7, 11, 23, 3, 5, 13, 17, 19; 56 rests):

| | plain_fight on | plain_fight off |
| :--- | :--- | :--- |
| All rests, one way | 19 of 56: 34% | 24 of 56: 43% |
| Rests that took an unshown landmark | 3 one way, 12 the other | 4 one way, 12 the other |
| **Rests that took none (today's score)** | **16 of 41: 39%** | **20 of 40: 50%** |

The lean is in the unshown-landmark rests, mostly each seed's first two. They aim at the landmarks near the medium planet's start, which stand on one side of it. Section 8.1 lets such a rest take the size that shows its landmark, so its side follows the map, not the swing's variety.

## The change (`horde_check.gd`, T30)

- **The batch runs the 8 view seeds** (`T30_SEEDS`), section 10. Every seed's row is as before.
- **The side line is judged over the rests that took no unshown landmark,** as the spread is (section 10's addendum). The all-rest share is printed and not judged.
- **The comparison with the switch off** (run length, the ground crossed) stays on the first three seeds (`T30_OFF_SEEDS`), so CI adds five runs, about four minutes.
- No weight is touched, and nothing outside the check changes.

## Checks

`horde_check --only=t30` with this park, on e81c598cf (the same code as c5f52d074):

| | Orb's state (`--trial`; plain_fight, down_grace, the tips and the lens on) | Main's state |
| :--- | :--- | :--- |
| T30, the whole | 12 checks, 0 failed | 11 checks, 0 failed |
| The batch | 56 swings, 15 took an unshown landmark; of the other 41, at most 20 in any 30° (half 20) and 39% one way | 56 swings, all on today's score: at most 25 in any 30° (half 28), 48% one way |
| Over all rests (printed) | 34% one way | 48% one way |
| The three seeds against the switch off | 19.57 min on, 19.42 off | 20.02 min on, 20.25 off |

CI's data job: 41 steps, 0 failed, on c5f52d074 with this park.

## Files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `t30-eight-seeds.patch` | Encounter | `sim/director/tools/horde_check.gd`: T30's seeds, its side line, its notes |

It applies on c5f52d074, today's main.
