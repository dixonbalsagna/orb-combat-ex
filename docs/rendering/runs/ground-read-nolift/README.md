# ground-read-nolift: the picture's ground reads in flattened craters skip the floor's lift where it cancels out

**RETIRED 2026-12-20: already on main** (`352ef0457`).

Rendering, 2026-12-02. The EP's brief before window 5, from Performance's `docs/perf/crater-floor-reads-2026-12-02.md` and World's `docs/world/pending/ground-read-nolift/`.

`ground-read-nolift.patch` (58 lines, sha1 b9900558) touches three files in `render/core/`. It applies after World's `ground-read-nolift.diff` (e51bd00e), on the EP's window-4 tree s472c and on main 913f3587. It is render only: the sim is untouched, so the golden doesn't move.

## The change

Four reads move to World's new store reads, as World's caller table has them:

| Where | Before | After |
| :--- | :--- | :--- |
| `tile_field.gd` `_body_at`, `_stand_ground` (where a fighter stands) | `g - WorldStore.parts(...)[3]` | `g - WorldStore.bowlsAt(...)` |
| `tile_ground.gd` `_profile` (the ground line in front of the fighters) | `h + minf(combine(parts) - (parts[0] - parts[3]), 0.0)` | `h + minf(WorldStore.marksLessCarried(...), 0.0)` |
| `ground_field.gd` `ground_at` | `... + combine(parts) - (parts[0] - parts[3])` | `... + WorldStore.marksLessCarried(...)` |

The tile bake (`tile_field.gd` 607) and the cover pass (935) stay on `parts`: both need the lift.

## Proof that the picture doesn't change

Record: `runs/913f3587/ground-read-nolift.txt`.

**The numbers.** Round World's special crater on planet 12 with the level floor on, 5,929 points, 4,148 of them with a lift:
- `bowlsAt` equals `parts()[3]` at every point.
- `marksLessCarried` equals the old read at 5,813 points. At the other 116 it differs by at most 0.00000000000006 units, float rounding.

**The pictures.** The same match, flatten on, the big dig in view, fighters hidden. World's pose recipe, with the seed fixed and the frame clock held so that two runs of one build match exactly. Channel by channel over 921,600 pixels:

| View | BEFORE \| AFTER | Control |
| :--- | :--- | :--- |
| Low, in the bowl, Reduce flashing on | 0 differ (two BEFORE runs also 0) | front line with the lift left in: 172,501 differ |
| Low, Reduce flashing off | 0 differ | |
| High over the bowl | 7 and 28 single pixels differ (two pairs) | |

`img/low-before-after-control.png`: BEFORE | AFTER above, the control and its difference below. No fighters.

**The high view has run noise of its own.** Even with the seed fixed and the clock held, two runs of one build differ there: BEFORE against BEFORE by 56 single pixels, AFTER against AFTER by 76, scattered over the far town and ground. BEFORE against AFTER (7 and 28) stays inside that noise. The low view, which is exact, is the test.

## Checked

On s472c + World's e51bd00e + this park, with the switch off as main ships:
- The EP's render-gate set exits 0 in all 25 runs: 24 render checks (the three feet checks and both determinism runs among them) and validate. VFX's effects_check exits 0 too.
- One Godot run at a time, a fresh data folder, below-normal priority.
- 0 shader or script errors in the logs.

## Performance's re-read (for the EP to book in a quiet window; not timed here)

1. **Trees.** Main with window 4 (913f3587), Performance's crater-flatten data (the switch on), and World's e51bd00e.
   - BEFORE is that tree; AFTER adds this park.
   - Re-take BEFORE too. The first reading had `crater-floor-b`, which World says no longer applies on top of e51bd00e.
2. **Hook.** Use `docs/perf/tools/crater-floor/hook-count.mjs --view`.
   - Its store anchors still match after e51bd00e.
   - Its who-reads tags look for `WorldStore.parts(` at the four reads this park changes. On the AFTER tree that step stops with "anchor not found". Tag `bowlsAt` and `marksLessCarried` the way `pfParts` tags `parts`.
3. **Read time, not counts.** World's fast path still enters the floor block the hook times, and skips only the field read inside it.
   - So `pfFlat` doesn't fall with this park, and a point that falls back to the whole read counts twice.
   - Compare `pfUs` and the frame times.
4. **Run.** `node docs/perf/tools/crater-floor/run-view.mjs --tree <hooked tree> --out <folder>` on each tree: the six cases, two repeats each.
5. **What to expect.**
   - Where a fighter stands (9 to 15% of today's cost) never measures the lift.
   - The front line and `ground_at` skip it where World's guard allows. Round planet 12's big crater that was 55% of points.
   - The tile bake (14 to 30%) is unchanged.
