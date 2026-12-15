# pane-check-drawn: pane_check reads where a chest is drawn, plays Versus by name, and can't hang (Rendering, 2026-12-14)

For Camera's `calm-panes` (docs/camera/pending/calm-panes/), to land in the same commit. One patch of mine, `pane-check.patch` (sha1 `9aa514d39a27`, `render/tools/pane_check.gd` only), against main at `44ad2ed10`. Beside it, for Camera, `camera-depth-on-globe.proposal.patch` (sha1 `a1ebff2a92fa`, `render/camera/split_frame.gd`): **Camera's file, a proposal, not mine to land.**

## What was red, and why

Camera saw 8 of pane_check's rows fail with calm-panes, and two faults on main as well. All of them come from one thing: **pane_check named no mode, so in Orb's full state it played a Pile-On.**
- **"The second pane's flash did not follow"** (on main, Orb's state): in that Pile-On, the "found" flash shows in neither pane. It isn't a split fault.
- **The script error at line 169 and the hang** (on main, Orb's state): in that Pile-On, fighter 0 is an away body that isn't drawn, so no cut-away hole is ever asked for. The building material never holds a `hole`, the read of it is a script error, and a script error in a headless coroutine never quits.
- **The 8 rows with calm-panes**: in a two-player Pile-On, Camera's frame takes its places as drawn on the round world (`SplitFrame.globe`), and the rows compared it with a flat point.

On main's own data none of this shows, because there the match is a Versus (the gate run passes).

## What changes in pane_check

1. **Its three matches are Versus by name** (`_versus(seed)`: the game's own setup with `"horde": false`), as every check should be (Orb's data defaults to a Pile-On). In Orb's state, on main, this alone takes it to 58 of 58.
2. **The hole read fails instead of hanging** when the material holds no hole.
3. **The chest rows read where the chest is drawn** (`_chest`): each pane's own camera, with the chest stood on the globe as the shaders stand it (bend.gdshaderinc `globe_place`, as `render/tools/drawn_place.gd` copies it), must land within 0.5 px of the rig's `SplitFrame.drawn_pos`, in every mode. Where the frame takes its places as drawn (`globe` > 0) its own sum, `screen_pos`, must be that place; elsewhere it must be the pane camera's flat sum, as before.
4. **A two-player Pile-On pass** (section 9) runs the same rows where Camera's correction is live: the sim plays a Pile-On and the rig's own switches for it (`curve`, `calm_two`, `pile_calm`) are on, in Orb's state. Its first row says whether the frame is taken as drawn exactly when those are on.

71 rows in all. The run prints the most a drawn chest is from the rig's drawn place.

## Results

| | Orb's state | main's data |
| :--- | :--- | :--- |
| main + parts 1 and 2 only (the drawn rows need calm-panes' `drawn_pos` and `globe`, so the patch itself can't land without it) | 58 of 58 (was a hang) | passes, as on main |
| main + calm-panes + this patch | **2 rows fail**: a body 600 units off the plane, at pitch 11 and 49, is drawn 6.7 and 4.4 px lower than `drawn_pos` says | the same 2 rows fail |
| main + calm-panes + Camera's proposal + this patch | **71 of 71, drawn chest 0.000 px from the rig's place**; the Pile-On pass is taken as drawn | **71 of 71, 0.000 px**; the Pile-On pass is not taken as drawn (`pile_calm` is a trial row, off in main's data), so its rows read the flat sum |

On main's data with calm-panes, Camera's grant line, the proposal and this patch, **the 15 render gates, feet_check and Camera's `pile_calm_check` (59 checks) all exit 0.** pane_check is 71 of 71 on its re-run (the gate run had the Pile-On row's first wording, which expected the correction on `curve` alone).

### The 2 rows: Camera's depth on the round world

`SplitFrame.project` puts a point on the curve by its place along the line, but for its depth it only scales it, `wz *= (r + wy) / r`. The shaders turn depth round the planet as well: a body `z` off the plane stands `h cos(z / r)` from the middle and `h sin(z / r)` across (`h = r + y`), so it is drawn a little lower than the rig's sum. At 600 units deep that is 4 to 7 px at these zooms. Depth is off in Orb's game, but a flight still leaves a fighter off the plane (Game Design's plane ease), so it can show.

`camera-depth-on-globe.proposal.patch` takes the depth round as the shaders do (the focus depth goes in as its own argument, so a body's depth from the plane is what turns). With it the drawn chest is exactly the rig's place (0.000 px), and the flat sum is unchanged (only the `r > 0` branch moves). **Camera's call**; their own checks (`pile_calm_check` and the sweep) want a run with it.

## On calm-panes v3 (2026-12-15, 02:20)

Camera's v3 candidate (`docs/camera/pending/calm-panes-v3-candidate/`, sha1 `832795933897`) takes the depth change in. The patch here applies to main `d54e9dd86` + v3 + Camera's grant unchanged, and **pane_check passes 71 of 71 in Orb's state, the drawn chest 0.000 px from the rig's place**, the two-player Pile-On pass taken as drawn. On main's data with v3, the grant and this patch, **the 15 render gates, feet_check and `pile_calm_check` (60) all exit 0**; pane_check 71 of 71, 0.000 px.

## Order

calm-panes and Camera's grant line in main.gd, Camera's depth change (or their own), then this patch, in one commit. Without the depth change, pane_check fails the 2 rows above. With calm-split it applies in either order (no shared file).
