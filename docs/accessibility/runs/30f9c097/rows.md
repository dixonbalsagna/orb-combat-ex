# G20 re-mark on main at 30f9c097 (Accessibility, 2026-12-03)

**This is a re-mark on main, not the candidate record** that RL-356 (e) asks for: nothing here was run on a release package. Window 4 (913f3587), UI's `c8-latched-charge` (dbf09499) and Accessibility's `v5-legend-contrast` (0949300a) are in this tree.

## How

A clean export of 30f9c097 in a scratch folder; every script through `tools/godot-run.sh`, one Godot job at a time at below-normal priority. Stills: a release web export of the same tree, one capture through Tools' guarded launcher (`docs/accessibility/tools/drive-capture.mjs`, session `a11y`, sky held at noon). The stills show fighters and are not committed. Verdict lines: `checks.txt`.

## Rows

Evidence: **run** = a script in `checks.txt`; **probe** = `docs/accessibility/tools/pause_mono_probe.gd`; **still** = measured or looked at on the stills above; **code** = read at 30f9c097, not run.

| Row | Mark | Evidence at 30f9c097 |
| :-- | :-- | :-- |
| C1, C2, C3 | PASS | run: `remap_test` 147 |
| C4 | PASS | run: `restart_check` save and check |
| C5 | PASS | run: `hud_check` 8902 |
| C6 | PASS | run: `hold_toggle_test` 88 |
| C7, C9, C10 | PASS | run: `strike_hub_test` 63 |
| C8 | **PASS** | run: `hud_check` (the two rows are listed with `three_strengths` off); `charge_test` 97 (latched charge and charges off at the layout). dbf09499 |
| C11 | PASS | run: `hub_test` 60; code: `data/input/layouts.json` `simple-pad` |
| C12 | UNPROVEN | person: tester sheet A1 |
| C13 | **FAIL** | code: `data/director/interrupts.json` `brawl` on; no hold-to-flurry in `sim/`, `ui/` or `data/` |
| C14 | PASS | run: `hud_check` (hidden-row rows) |
| C15 | PASS | run: `dev_keys_check` 54; code: `dev_keys` false |
| P1 | PASS | probe (keyboard P); code: pad Start, `render/core/main.gd` 1599 |
| P2 | PASS | code: `main.gd` 1773, `ui_hud.request_quit` |
| P3, P4 | PASS | run: `hud_check` (the dropped-pad and focus rows) |
| P5 | PASS | probe: intro and mid-match. Finisher and struggle: code only (the pause does not read the sim's state) |
| P6 | PASS | run: `restart_check` quits from the pause menu; `report_pad_walk` 11 steps, pad only |
| V1 | PASS | run: `text_size_check` 2702 |
| V2, V3 | PASS | run: `screen_sweep` at 1280x720 and 1280x800, 24 states each: smallest text 14 px, nothing off screen |
| V4 | UNPROVEN | person: A2 |
| V5 | **PASS** | still: on ten match stills with pale cliffs behind the plates, plate names 9.2:1 or better, the CPU tag 6.6 (it was 2.8), captions 12.9, the teaching chip 6.9. Code: plate and legend scrims at `SCRIM_ALPHA` (full ink holds 4.9:1 over pure white). The legend's words were not on a still. 0949300a |
| V6 | PASS | run: `hud_check` (colour-vision rows) |
| V7 | PASS | still: the two fighters tell apart in grey in four frames |
| V8 | PASS | run: `hud_check` (marker rows); code: `minimal_hud` on |
| V9 | N/A | code: `minimal_hud` on |
| V10 | UNPROVEN | person: A3. Code: no colour carries wear or stance (`anim_fighter.gd` 5305, 5331; `look.gd` 860, 867); run: `anim_check` 10689 |
| M1 | PASS | code: `reduce_flashing` default on; run: `hud_check` (the locked rows). Friends' builds lock it on (RL-358), which only a package record can show |
| M2 | PASS | run: `hud_check` (notice rows) |
| M3 | PASS | run: `dev_keys_check` |
| M4 | PASS | code: `main.gd` `_shake` scales by the setting, so 0 is none |
| M5 | PASS | code; run: `anim_check`, `hud_check` |
| M6 | PASS | code; run: `restart_check` (the choices stay) |
| M7 | N/A | ruling: `hit-pause-ruling.md` |
| H1 | N/A | code: `live_barks.json` `enabled: false` (RL-355) |
| H2, H3 | PASS | run: `hud_check` (caption rows); still: "Grist: cry of pain" and "Heavy hit" at the bottom edge |
| H4 | PASS | run: `restart_check` (the volume is in force after a restart) |
| H5 | PASS | probe: mono on and off at the master bus. Not heard by a person |
| H6 | UNPROVEN | person: A4 |
| H7 | MISSING | code: `answer_alert` off. Its split-screen part (UI's `beam-alert-split`) **lands with s473**; that does not switch the alert on |
| H8 | PASS | run: `haptics_test` 80 (the option off plans nothing) |
| U1 | PASS | run: `difficulty_check` |
| U2 | PASS | code; run: `hud_check` |
| U3 | PASS | run: `hud_check`; still: the compact legend and the teaching chip |
| U4 | MISSING | code: `ui/data/modes.json` practice is `coming` |

## Count

**50 rows: 40 pass, 1 fail, 2 missing, 4 unproven, 3 not applicable.** RL-356's required set (P1 to P6, M1 to M4, C15, V5, C8) is all PASS on main.

## What still keeps G20 red

| What | Rows | Owner |
| :-- | :-- | :-- |
| No record on a candidate's own release package in `docs/accessibility/runs/<sha>/` (RL-356 (e)) | all | Tools (the package), then Accessibility (the marking) |
| Said in plain words before play, not fixed: on the tester sheet since 1fc02300 | C13, H7, U4 | C13 Controls and Encounter (Orb first); H7 UI (Orb's answers, Legal's edge-line ruling); U4 UI, Encounter, Game Design |
| Asked on the tester sheet; a person's answer | C12 (A1), V4 (A2), V10 (A3), H6 (A4) | QA (the sheet), the testers |
| The EP's agreement to the signed statement in `../../g20-open-rows.md` | | EP |
