# Two core checks on the old opening, again (Simulation, 2026-12-07; window 9b)

**Why:** in window 9b's certification (`docs/sim/runs/fdc0ed4dc/window9b/`), two of Simulation's CI checks fail on the final tree:
- `beam_segments_check --ci`: 3 rows;
- `frame_check`: 1 row.

**The opening band alone moves them.** Both fail on main fdc0ed4dc with World's `opening-band.patch` and `opening-band-sizes.patch` alone (`planet.json` `touchClear` 2400, `touchReach` 3100). They pass with each of the window's other pieces alone.

**Not a fault.** Each row stands on the default world's opening, which now opens at a town's edge. The fix pins the old opening, as window 8's `parity-old-opening` and `w8-core-pins` did. Check-only: the golden doesn't move.

## The patch

`w9b-core-pins.patch`, sha1 **6e3d317a**:
- **Files:** `sim/core/tools/beam_segments_check.gd` and `sim/core/tools/frame_check.gd` (both Simulation's). +8, −2. No CRLF.
- **Where it applies:** on main fdc0ed4dc and on window 9b's final tree.

**`beam_segments_check.gd`:** `WorldPin.oldOpening()` (World's test pin, `touchClear` 0) first in `_run_all`. Each check is its own process, so nothing is put back.

**`frame_check.gd`:** `_aimFollow` runs through the existing `_oldOpening` helper, beside `_swing` and `_poses` (`w8-core-pins`).

## The rows

| Check, row | On the opening band | Why |
| :--- | :--- | :--- |
| `beam_segments_check`: "a fighter who never enters the stream takes nothing, and is told DODGED" | 0.0 taken, but told MISS | Every row stages the pair 600 over the ground at the default world's opening (the trial's places). The band opens at a town's edge, where towers stand taller than that, so the beam meets a building and reads as a miss. |
| `beam_segments_check`: "two streams aimed within 15 degrees of each other always start a struggle" | no struggle at any gap | The same: the fronts meet buildings before they meet each other. |
| `beam_segments_check`: "a steady stream carves as the trial's straight beam" | the ground moved 2,007 against 1,818 | The carve site is picked near the opening, so it is another site in another town. |
| `frame_check`, aim: "the swing moved its face in depth" | 42 units in 34 ticks | `_aimFollow`'s flight at a building (seed 11, planet 7, touch 2) stands near the pivot at the new opening, as `_poses`' building did in window 8. |

## The proof

On window 9b's final tree with this patch, as CI runs them (`tools/gate.mjs`, the tree's own `godot-run.sh`, headless, below-normal priority, a new data folder each):
- `beam_segments_check --ci`: **0 failed**, exit 0;
- `frame_check`: **PASS**, exit 0;
- `frame_check --negative-control`: **PASS**, every break caught.

Records: `docs/sim/runs/fdc0ed4dc/window9b/records/` (`pin_*`, and `att_*` for the attribution).

## NEEDS FROM EP

It lands with window 9b, beside World's opening band. No grant: both files are Simulation's.
