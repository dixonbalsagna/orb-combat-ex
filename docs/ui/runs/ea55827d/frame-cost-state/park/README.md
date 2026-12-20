# Parked: frame_cost_check starts every run with nothing saved

UI & UX, 2026-12-19, on the EP's brief: explain the one failure the labels park's gates saw. **A fault already on main, in UI's own check; the labels park did not cause it.** It applies on main on its own and can land first.

## The patch

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `frame-cost-state.patch` | UI | `ui/tools/frame_cost_check.gd`: each run saves to its own file, emptied first; written at once; the player's `ui_prefs.json` is not touched | ea8c155848ee |

## Cause

The HUD says "Press F9 to report a problem" six seconds into a match, for a player's first two matches, counted in `taught_report_n` in `user://ui_prefs.json`. The check plays each Pile-On twice (savings off, then on) on that one file.

- Folder starts at 0: both runs show the line. Same picture.
- Folder starts at 2: neither shows it. Same picture.
- **Folder starts at 1: the first run shows it and counts to 2, the second does not.** "Pile-On: all 900 frames draw the same with the savings on (first difference: 361)", one failed.

The failing run was the only one made on a folder the full `hud_check` had just used; its own run then left the count at 2, so every rerun passed.

CI passes today because the steps before this one leave no count of 1 on its fresh runner. Any new step that did would turn it red.

## Proof

- A folder seeded with `{"taught_report_n":1}` fails the same way at frame 361 **with and without** the labels park. The differing field is the fighter's teaching line: "Press F9 to report a problem" in one run, empty in the other.
- With the fix, the same seed passes 14 of 14, without the labels park, with it, and in Orb's state, twice each.
- Before the reproduction, 33 full runs on fresh or settled folders had all passed (12 with the labels park, 11 without, 10 in Orb's state): `runs/frame-cost-loops.txt`.

## Ruled out

The strip's quarter-second wall-clock cache: no building falls in that Pile-On, and on every frame the cached list matched a fresh one.
