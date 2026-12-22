# A cheap list for the city view (World's read for Rendering, 2026-12-21; a note, Rendering owns the fix)

Asked by the EP: Rendering's profile (docs/rendering/city-view-profile-2026-12-21.md) says the planet refresh builds a list of 430 to 470 of 3,055 buildings every frame and visits them. Is there a cheap World-side list, by region or "changed since a tick", that makes the visit small? Read from main 8f7bffde2.

## The answer

**Yes for "changed", and it is already in the state: no new World list is needed.** Every number about a building that changes in a match, and that the view's fast test compares (`alive`, `fmask`, `hp`, and `popAlive` for the figures), is bound into the state's packed arrays, `S.hold.alive`, `.fmask`, `.hp`, `.popAlive`, one entry a building by its index (`sim/core/state.gd`, `class Hold`). A `Building`'s getters read them; nothing keeps a copy of its own. So the change list is a comparison of each array with the copy Rendering kept last frame: whole array first (native), then 64-entry slices of an array that differs, then the entries of a slice that differs. `planet_view.gd` already finds dirty ground columns this way (`_dirty_feet`).

It is better than a list World would keep:
- it cannot miss a writer (damage, floors, collateral moving people with no event, a campaign turn, a rollback);
- it needs no sim field, no hash line and no grant;
- it is right for any reader that was away for any number of ticks, so there is no "since tick N" to track.

**By region: no.** Rendering's own bins by direction (`_in_cap`) already answer "what can this view show", and World's buckets (`S.bIdx`) are by strip x, which moves when the course turns. World has nothing better to offer there.

## What the visit set would be

Now, every frame: everything the view can show, plus the touched, plus a slice. It could be:

1. the buildings **whose entry changed** in the four arrays since the last refresh (and `hold.bX`, `.bZ` on a field world, where a turn moves every pose: then visit all, as a turn does need);
2. those this frame's events touched, those a hit, a fall or a drop is under way on, those owed figures (as now);
3. those on dirty ground (as now);
4. those **new to the view**: in this frame's list and not in last frame's (`_view_at[bi] != _frame - 1`), so one that changed while off screen is compared when it comes back;
5. the rotating slice (as now), as the safety net.

The list of what the view can show is still built (0.4 to 0.6 ms in the profile; it can be kept while the view has not moved). The visits (1.3 to 1.4 ms, about 3 µs each) fall to the handful in 1 to 4.

## Measured

Scratch benches, headless, on a loaded PC at below-normal priority (upper bounds), 3,055 buildings:

| Buildings changed since the last look | Finding them, all four arrays |
| :-- | --: |
| none | about 2 µs (four whole compares) |
| 1 | about 40 µs |
| 30 | about 190 µs |
| 300 (a great blast) | about 430 µs |

A 35 s AI match at Orb's opening (seed 7, touch 3) changed no building in any tick, so the idle cost is the usual one there; how many change a frame in a city fight is not measured yet. Against 1.3 to 1.4 ms of visits now, even the 300 case is cheaper, and those 300 then need their visit as they do today.

## Cautions for Rendering

- Keep a **copy** (`duplicate()`) of each array, not the array: the sim writes them in place.
- The arrays are compared by index and content, so a restore or a rollback needs nothing special; a new world (a different building count) is a full visit.
- `fdmg` (damage a floor) is not in the list and the fast test does not read it; a floors hit also lowers `hp`.
- `_visit` does a little besides comparing (`_later`, `_owed`, `_grow`, `_moved_owed`): a building that is skipped must not be one of those, which 2 covers for the ones the sim drives.
