# Parked: window 9b's old-opening pins for struggle_far_check, peak_shot_check and reduced_pan_cap_check (check-only, golden-neutral)

Camera, 2026-12-08, on the EP's brief (window 9b blocker): three camera checks fail on the landing tree land-w9b (8e27bc400) and pass on main f27e3e6eb.

## Verdict: the setup moved, not the picture

All three follow the place where the fight opens, not 9b's code. Each was run three ways (records: `docs/camera/runs/8e27bc40/w9b-camera-pins/`):

| Check | 9b as it is | 9b, old opening pinned | main's code with only 9b's `planet.json` and `sizes.json` |
| :--- | :--- | :--- | :--- |
| struggle_far_check | 3 of 11 failed | 11 passed | 3 of 11 failed, the same three rows, same numbers |
| peak_shot_check | 3 of 24 failed (split 32, 11.83 e-folds/s, tier 4 33818) | 24 passed (split 0, 3.05 e-folds/s, tier 4 31442) | 3 of 24 failed, identical numbers |
| reduced_pan_cap_check | 14 of 141 failed | 141 passed | 15 of 141 failed, the same rows plus one |

Main's code fails the same way at the new place, so neither the opening band's code nor rush-drop-cap (25552454b) nor any other 9b change causes these failures. What moved is where each check's fixed setup stands. One line of evidence each:
- **struggle_far**: at the new opening (seed 12345, default world) a hill rises up to 585 units above the pair's flight height between them, 3,000 apart. P1's beam carves it (the ground there drops by about 50), the warning never comes and nobody fires back. Whether a struggle starts is the sim's call; the camera can't cause it. 1,500 apart still passes.
- **peak_shot**: at the new opening (seed 7) the idle pair stand 954 apart, with their ground about 790 apart in height, so the screen is already split (sep 0.97) when the check stages the send. The 32 split ticks and the 11.83 e-folds/s are that split closing under the shot (ticks 0 to 31). A real launch starts at contact, in one view. Tier 4's 33818 comes from the same staged start.
- **reduced_pan_cap**: every failing row is "energy model, top power ... (arc off)". The check forces the launch arc off there (`DirArc.setForce(0)`), but the shipped data has it on (`data/director/launch.json` arc.enabled true). Planet 7 touch 2 now opens somewhere else, so those rows' sends land differently. Every arc-on row passes at the new place.

## The change

Each check's `_initialize` now calls `WorldPin.oldOpening()` first, with three comment lines saying why, worded as Encounter's 9b pins (`docs/director/pending/w9b-opening-pins/`) are. `WorldPin.oldOpening()` is the tests-only helper in `sim/world/tools/pin.gd`, on main since window 8: touchClear 0 (which also turns the touchReach band off), planets forgotten, this process's memory only. No rule, data or shipped code changes, so the golden can't move.

| Patch | Owner | What | sha1 (of the file) | sha256 | Lines |
| :--- | :--- | :--- | :--- | :--- | ---: |
| `w9b-camera-pins.patch` | Camera | `render/camera/tests/struggle_far_check.gd`, `peak_shot_check.gd`, `reduced_pan_cap_check.gd`: one call and three comment lines at the head of each `_initialize` | 2f92616131d49d28c0b0c9f703d018a200f67cb8 | 8049908e26b2b25b7a9e0b60ca0182882d58603cc0afb33fd4f0926cd73b2512 | 12 added, 0 removed |

**Proof on the patch itself.** A fresh archive of land-w9b with this file applied: struggle_far 11 passed, peak_shot 24 passed, reduced_pan_cap 141 passed (records: the "patched" sections).

**Landing.** `git -c core.autocrlf=false apply` on land-w9b (8e27bc400). No 9b commit touches these three files, so it also applies on main f27e3e6eb. 0 CRLF.

## Later item, not a 9b fault

The new place shows that a peak shot staged from an open split closes the split under the shot at about 4 times the zoom rate cap (peakRate 3). No real launch starts split, so this is recorded only. The reduced pan cap's arc-off rows at the new place are the same: real sends, but in a setting the game doesn't ship.
