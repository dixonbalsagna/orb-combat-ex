# opening-height: CI fix for pile_calm_check's "two, the opening" (Camera, 2026-12-20)

CI was red on 3ce1cd569, job "Godot headless check (the VFX hash)", step pile_calm_check (main's state): 1 of 84 failed. The row "two, the opening: … within 0.26 of the height … (at most 0.20)".

## Cause (bisected)

reduced-calm-open (23a5c987c): under Reduce flashing, a two-player Pile-On split opens over 0.6 s instead of 0.28 s. The row runs with Reduce flashing on (the check's default), so the slower opening applies there.

| pile_calm_check --two, main's state | The opening row |
| :--- | :--- |
| 0791cef54 | 0.26, FAIL |
| 0791cef54 with the old opening restored | 0.17, ok |
| 0791cef54 with this patch | 0.07, ok |

The mechanism: while the split opens, each half's camera blends the one view's camera with its own, weighted by how far the divider has come. A climbing player is drawn at different heights in the two. Over a 0.6 s opening he climbs further before his half's own camera takes over, so his drawn height drifts further from his half's place for him.

## The fix (`opening-height.patch`, against 0791cef54; applies, 0 CR)

`render/camera/split_rig.gd`, `_outputs`: with calm-panes, two players and Reduce flashing on, only while the split opens:
- the divider and the blend across still go at the opening's own pace (0.6 s);
- the blend up and down goes at the hurried opening's (`sep × POC_PANE_OPEN_REDUCED / POC_PANE_OPEN`, capped at 1).

The same holds in the blend made where the player is drawn (pitch or depth). The flash fix was the sweep across the bright hill; up and down is the climbing player's own height.

`render/camera/tests/pile_calm_check.gd`: the row's line says "their place" (the EP's note).

## Why not change the 0.20 line

The line is the right rule: a half that leaves a climbing player at the one view's wide, low height while it opens is the fault Rendering's wander-off clip found. A slower opening shouldn't get a looser line.

## Records

See `results.txt`.
