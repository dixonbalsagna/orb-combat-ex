# juggle-pin: juggle_check's short send and hop allow LAND_EPS's early landing (Simulation, 2026-12-22)

On main + batch 2, `sim/core/tools/juggle_check.gd` fails two rows that pass on main: "a short send hangs hangTicks (37 against 40)" and "... 0.5 bh along its way (31.1)". It's the check's tolerance, not the juggle and not batch 2's game. **It lands with batch 2 or before it.**

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `juggle-pin.patch` | 6bec3a1e | `sim/core/tools/juggle_check.gd` (two rows) | Simulation's |

It applies on HEAD and on HEAD + batch 2; 0 CR bytes. The game's code is unchanged.

## The cause

The juggle fix (f8ce8b580) lands a falling body once it's within `LAND_EPS` (2 units) of the surface. The short send falls slowly at the hang's pace (0.5): about 0.8 units a tick near the end, so it can land up to 3 ticks early.
- **On main** it landed 2 ticks early (38): inside the row's 2 ticks, by a hair.
- **Batch 2's ground** at the check's flat spot (the search finds a different one) is 0.2 units higher where it comes down, so it lands 3 early (37). The hop falls short the same way (31.1 against 37.5, the row allowed 6).

A probe tick by tick shows the same arc on both, and the landing by `LAND_EPS` one tick apart.

## The fix

- **The short send:** allows up to `ceil(LAND_EPS / (100 × pace × DT))` ticks early, the arc's own fall at its pace (3 here), and 2 late as before.
- **The hop:** allows 9 units, for the same early landing.

## Gates

- `juggle_check` passes on main (38 ticks) and on main + batch 2 (37 ticks).
- Its negative control is still caught: no hang, 19 ticks against 40.
