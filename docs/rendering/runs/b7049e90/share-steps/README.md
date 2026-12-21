# Park: share-steps (Rendering, 2026-12-21)

Rendering's part of the Big planet's long loading frames (`docs/rendering/big-planet-load-stall-2026-12-21.md`): the match build's one long step. World's part, the match world built in one piece, is World's owed stepped match start.

## What it was

`PlanetView._bs_share` ran four jobs in one build step: the ground's rows, the props, the walls set back (`_find_back`) and the cover. On a Big planet it took 1.46 s (busy PC), most likely QA's 1 s "match" frame (`docs/qa/runs/790c2477/smoke/`).

`_find_back` was 1.02 s of that. It is the draw rule that stops two buildings' shared front wall from strobing.
- For each building, it compared every building within the widest building's width along the line, whatever its depth.
- On the Big planet's 6,954 buildings, one of them is 6,932 units wide: 1.28 million comparisons, which found 0 pairs.

## What changed

| File | Change |
|---|---|
| `render/core/planet_view.gd` | **Three build steps instead of one.** `_bs_ground`, `_bs_props` and `_bs_back` run the ground's rows, the props and `_find_back`, a step each, in the order they ran inside `_bs_share`. `_bs_share` keeps the rest, and a second pane's copy of the first's. Main draws nothing between build steps and the sim is held (`main.frame`), so the result is the same. |
| | **`_find_back` through bands of depth.** Its rule is now a static function of the buildings (`back_of`). A building is compared only with those in its own band of front depth (24 units, the pair rule's limit) and the two bands beside it. The comparison runs along the line as far as the old sweep went (its stopping point found by a binary search), and the pairs are noted in the old order, so the result is the old one. Where that reckoning can't hold, it sweeps as before: a building off the wrapped line, or a line shorter than twice the widest building. |
| `render/tools/back_check.gd` (+ `.uid`, new) | `back_of` against the old sweep, which is kept in the check unchanged. Building places are read both ways (the tile ground's generation place, and the sim's x). |

## Same result

`back_check.gd`: **28 rows, all the same value for every building.**
- **Real matches:**
  - the hand-made arena: 118 buildings;
  - the default world, seeds 1 and 5: 3,055 buildings each;
  - a gen 2 ring;
  - the small planet: 880 buildings;
  - with `--big`, the Big planet: 6,954 buildings.
- **Seeded made-up rows** (three seeds), because today's worlds lay no two walls on one line:
  - each case sets 146 to 181 buildings back, through chains of overlapping fronts, rows across the line's seam, and a building a fifth of the line wide;
  - each also runs in the two fallback modes.

`--negative-control` zeroes one set-back in each case that has pairs: exactly 18 failures.

## Measured (busy PC, `back_check`)

| | Old | New |
|---|---|---|
| Big planet, 6,954 buildings | 891 to 899 ms | 57 to 64 ms |
| Default world, 3,055 buildings | 243 to 386 ms | 21 to 42 ms |
| Small planet, 880 buildings | 28 to 34 ms | 5 to 6 ms |

**The match build on the Big planet** (Rendering's probe: the game's own Start of a Pile-On on Big, Orb's state, headless, a busy PC with 12 other Godot processes):
- the build's longest frame is **0.30 s, against 1.47 s before**;
- four frames of 0.22 to 0.30 s are left, each a single step of its own (the props, the cover and the first picture read 0.2 to 0.23 s each in the earlier probe);
- the 10.7 s frame where the load ends is World's world build, unchanged here.

## Gates

On a scratch copy of main `cae0a7229` (`render/` and `sim/` as on HEAD) with this park, in main's data and then in Orb's state:

- **Main's data:** every render gate (after, cue, depth, flash, flash_reg, flight, ground, hud_words, lane, open, pane, patch, shape, sky, stage, fore_line, tile, drawn_place, ground_link, shadow_share, crater_still, drawn --tiles, ground_marks), dev_keys, horde_draw, determinism (default and `--intro`), the drawn check and `back_check` all pass.
- **Orb's state:** everything passes but `crater_still`, which fails 3 rows: back 5.99 units, still p99 6.12 px, shake 0.0964 units. **The same 3 rows fail with the same numbers with HEAD's `planet_view.gd`**, so the failure is already on main and not this park's. It is reported separately.
- `back_check --negative-control`: exactly 18 failures in both states.
- **CI's data job** on HEAD `d2fafa6ca` with this park and its grant: 46 steps, 0 failed. Without the grant, `check-scripts-table` fails once, because a new check must be in CI, in the gate or given a reason.
- **The landing gate's other render checks**, on HEAD `d2fafa6ca` with this park in main's data: seam_sweep (1280x720), feet_check (and `--size=big --split`), rebake_reach and back_check all pass. The slow feet variants (600 to 900 s) are left to the landing gate.

**The look gate.** Nothing on screen changes:
- the set-back of every building is the old value (`back_check`, 28 rows);
- the split steps run the same functions in the same order;
- main draws nothing between build steps.

So no picture is shown; the loading screen only stops freezing for the length of the old step.

## Cut

- `apply.patch` (3 files) is cut on HEAD's `render/core/planet_view.gd`. It applies on HEAD `3ae81d9fe` (check only) and on `d2fafa6ca` (applied, for the data job).
- **`grant-ep-render-gates.patch`** (the EP's `docs/ep/gate/render-gates.sh`, one line): `run back_check` in the landing gate's third group. Without it the data job's `check-scripts-table` ratchet fails.
- The check is not in CI. Tools can take it into `godot-sim-b` without `--big` if the EP wants it there (33 s on a busy PC, four planets built cold).
