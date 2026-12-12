# Parked: outside_check stages its fighters clear of the ground, and names its mode

Encounter, 2026-12-12, on `06562e3bf`. One file of mine, `sim/director/tools/outside_check.gd`. No game code changes, so nothing a player sees changes and the golden can't move.

    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/outside-check/outside-check.patch

## The red row was stale

"A blow from outside lands on a man in a trade of his own" failed on main. The rule is right, and the stage was wrong. Measured at the press:

| | Read |
| :--- | :--- |
| How far the man is | 255.7 units: 177.6 along and 183.9 up |
| How far a blow from outside reaches | 225 units (3 body heights, centre to centre) |
| Before the trade starts | 218.7, so it was 6 units from failing as it stood |

The check stood its fighters on the ground where the fight opens. World moved that opening on 7 December (`4613fe5b1`, `0f112eaa5`), onto a slope: 140 units along, the ground is 168 higher. In a trade the pair is kept level with the higher of the two, so they climbed out of his reach. His press then went to his own fight, as Game Design's rule says.

## What changed

- The main setup puts all four level, above the highest ground its rows use. Where the fight opens no longer matters.
- Every setup names its mode (`"horde": false`). In Orb's full state the old one played a Pile-On and hit 79 script errors.
- The trade row prints the distance, and a new row checks its stage: the man is in a string and in reach as the press goes.
- "... and ends his string" passed even when no blow had landed. Now it needs the blow.
- A new row: an enemy across who is beside him but more than the reach above is not a target.

## Proof

| Run | Result |
| :--- | :--- |
| As it was | main: 1 row red. Orb's full state: 79 script errors |
| With this patch | main and Orb's full state: all pass |
| As it was, with World's old opening put back | main: all pass, so the opening is the cause |
| A blow from outside no longer ends his string (fault put back) | "... and ends his string" fails |
| The reach doubled (fault put back) | The new row fails |

The whole run, with the other 33 checks, is in `docs/director/runs/06562e3bf/director-checks/`.

**CI:** it comes with the other checks, in the one step proposed in `docs/director/pending/director-checks/README.md`.
