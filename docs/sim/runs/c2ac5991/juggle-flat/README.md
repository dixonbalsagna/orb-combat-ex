# juggle-flat: juggle_check finds its flat ground densely (Simulation, 2026-12-22; follow-up to c2ac59914)

The EP's ask after juggle-pin (c2ac59914, the `LAND_EPS` window): pin the arc rows to ground World's changes can't move.

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `juggle-flat.patch` | d185d1cc | `sim/core/tools/juggle_check.gd` (`_flat`) | Simulation's |

It applies on HEAD (after c2ac59914); 0 CR bytes. The game's code is unchanged.

## What was under the spot

**Raised ground, nothing standing.** No heap and no roof: `standingAt` reads ground the whole way.
- Batch 2 moves which stretch the search finds (113,758 along, not 139,742).
- At the new spot the ground where the short send comes down is 0.37 above its start. On main's spot it was 0.17. A probe tick by tick shows the same arc on both.
- The juggle lands a falling body within `LAND_EPS` (2 units) of the surface. 0.2 units more ground under the landing made it land a tick sooner: 37 against 38.

## The fix

The search sampled four points (±100 and ±200) within 3 units, so a rise, a heap or a plinth between them went unseen. Now it samples **every 25 units for 300 either way, within 1 unit, dry, with no roof**.
- Main and main + batch 2 now both find ground where the short send lands at 38 ticks: the same 2-early by `LAND_EPS` on flat ground.
- A later World change that leaves no such stretch makes the row fail on its own line ("a flat stretch to fly over"), not move by a tick.

## Gates

- `juggle_check` passes on main (38 ticks) and on main + batch 2 (38 ticks).
- Its negative control is still caught (19 against 40).
