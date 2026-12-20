# calm-windows-trial: calmer window grids and pale towers under Reduce flashing, a switch for Orb to compare

**RETIRED 2026-12-20 (the EP's call): never landed.** G4's last open reading is Camera's opening pace, not the ground or the windows; the calm levers that landed are HEAT_CALM, SPREAD_CALM, CRATER_CALM_S and CHAR_CALM.

Rendering, 2026-12-02. The EP's brief from Tools' G4 plan (`docs/tools/g4-plan.md`, Rendering 1).

`calm-windows-trial.patch` (109 lines, sha1 334253f0) touches `render/core/look.gd`, `main.gd`, `planet_view.gd` and `render/shaders/building.gdshader`. It applies on main 42af4e01. Render only, so golden-neutral.

**Off by default: the default look does not change.** The page word `calmwin` turns it on, on local builds only (a local-only word, like `nocover`). It acts only under Reduce flashing.

## What the trial does

Under Reduce flashing (`building.gdshader` 7d):
1. **Every look's panes are held to their wall** by the contrast budget (`PATTERN_BUDGET`, 0.085 of relative luminance), as downtown's bands already are (7b). Dark slits on a pale tower turn pale grey; light panes on a dark tower darken.
2. **A lit pane is no brighter than `CALM_LIT_BUDGET` (0.12) over its wall** as the night lights it, in its own warm colour. Lit windows stay amber, dimmer.

`img/facades-main-vs-trial.png`: main | the trial, three facades from the stretches below. No fighters.

## What it does to G4's four stretches

Same match, main against the trial, Reduce flashing on. The primary reading (Legal's line is 2.5), at the analyser's default scale / at full size:

| Stretch | Main | With the trial |
| :--- | :--- | :--- |
| ai-9 602-715 | 3 / 3 | **4 / 4** |
| ai-7 728-781 | 3 / 3 | 2 / 2 |
| ai-RIVAL-100 3103-3211 | 3 / 3 | 2.5 / 2.5 |
| rushcity 311-490 | 2 / 3 | 2 / 2 |

- It helps three stretches and makes ai-9 a step worse.
- It changes only window pixels, but windows are a quarter to a half of what changes in a city pan. The rest is building outlines and ground under the camera's motion (Tools' cause F, Camera's).
- So calmer windows move which changes pair up more than they remove them. This is not a dependable G4 fix.
- A version with lit panes at 0.08 was no better (record).

Readings are windows of the clips at one picture size, not Tools' four full readings. Record: `runs/913f3587/calm-windows-trial.txt`.

## The look

- Windows on pale walls lose their definition: a pale tower reads as a near-blank slab with faint marks.
- Village and house windows soften. Lit windows stay warm, dimmer.
- This is Orb's question 3 in the G4 plan ("Would a calmer night city, dimmer windows, be acceptable?"). Orb has rejected a washed-out "calm" look as the default (`docs/ep/taste.md`), so it stays off unless Orb picks it.
- The side-by-side stills and GIFs of every stretch, both modes, show the fighters and stay in scratch (path in the report).

## Checked

- **Off is unchanged:** the trial build with the switch off against main, 0 pixels differ in 114 frames.
- **Normal mode is unchanged:** with the switch on, Reduce flashing off, 0 pixels differ in two stretches (283 frames).
- **Gates** on main 913f3587 + the patch: the EP's render-gate set, all 25 runs (24 render checks and validate), exits 0; VFX's effects_check exits 0; 0 shader or script errors. One Godot run at a time, with a fresh data folder.
