# meet-stop-dents: a body that stops against a wall dents it (Simulation, 2026-12-22)

**Answer: yes, and the code already does it.** `SimMeet.decide` gives a stop a loss, and `WorldBrunt.take` has no stop case, so it dents like a bounce. Only `take`'s comment said "nothing". No behaviour or golden changes.

| What | Where | Whose |
| :--- | :--- | :--- |
| A check row: a 600 stop takes 0.44 off a house, hit points fall, the body takes no hurt | `sim/core/tools/meet_check.gd` (in the tree) | Simulation's |
| The interface doc says it | `docs/architecture/projectile-meet.md` (in the tree) | Simulation's |
| The comment on `take` | `grant-world-comment.patch` | **World's (a grant)** |

`meet_check`: 31 rows, 0 failed, on a clean copy of HEAD (`docs/sim/runs/b8dc421f9/meet-stop-dents/`).

**For Game Design.** A knock at 800 head on takes 0.79 of a house's strength of 1, so **a house falls to its second knock**. A stop also splashes the neighbours and throws a little debris, as a bounce does.
