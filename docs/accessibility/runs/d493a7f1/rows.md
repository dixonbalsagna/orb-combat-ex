# G20 re-mark on the rehearsal candidate d493a7f1 (Accessibility, 2026-12-06)

**This is a re-mark of the candidate's own data on main, not the record on a release package** that RL-356 (e) asks for: no package of d493a7f1 for friends exists (the testers' package is refused until G8, `docs/tools/runs/d493a7f1/candidate-rehearsal/`). A testers' package is "exactly main" with the trial switches off (`tools/trial-switches.json`), so main's data is what a package would carry, but a package can still flip `testers_package`, `lock_reduce_flashing` and `dev_keys`, and only a package record shows that.

## How (the method of `runs/30f9c097/`)

A clean export of d493a7f1 into a scratch folder (`git archive`, no local edits), every script through `tools/godot-run.sh`, one job at a time at below-normal priority. Stills: a release web export of the same tree, one capture through Tools' guarded launcher (`docs/accessibility/tools/drive-capture.mjs`, session `a11y`, sky held at noon, the same key sequence as at 30f9c097). The stills show fighters and are not committed. Verdict lines: `checks.txt`.

## What changed between 30f9c097 and d493a7f1 (209 commits) that touches a row

Read from the diff of `ui/`, `sim/input/`, `data/input/`, `render/core/`, `render/camera/`, `render/anim/`, `audio/` and `data/`.

| Change | Commit | Rows it touches |
| :-- | :-- | :-- |
| Beam alert in split screen, one mark per half, each player's own alert; UI's words | 9712622f, 7dec3a94 | H7 (still off) |
| Play over a network: menus, cards, join and host flow; Reduce flashing held on in a network match, not saved (`UiData.rf_net_lock`, Legal RL-362, RL-364) | 0d6c15ac, 78799ada, f3f5dd13 and others | M1, M2, C14, V1 to V3. **Not in a friends' package:** the mode row reads "coming" and `testers` is false (`ui/data/modes.json`), the link loads only in a build that packs `net/` (`render/core/main.gd` `LAN_LINK`) |
| `switches.fastSettle` and `strike.fastAt` (Controls); **off** | 9f870f82 | C7, C10 (nothing changes while off); new `fast_settle_test` 22 checks |
| Camera: `reducedPanCap`, `reducedLayoutCalm`, snap-miss split; **off on main**, in the owner's trial build only | 2b5e4c35, 7401342c, 9df22c69 | M5, M6 (they would calm the camera under Reduce flashing once on) |
| The snap's sounds (dart, miss, held charge); heard only with the gravity well on, and **the well is off on main** (`data/fight/well.json`) | e6ea764d | H2, H6 (see watch below) |
| Wear: `wearPerDamage` 300 to 260; the aura holds longer in a brawl; snap poses, charge plant | window 6 | V10 (no new colour carrier; `anim_check` passes) |
| Plate: a network tag instead of YOU or CPU in a network match; nothing else; legend and scrims untouched | 0d6c15ac | V5 |
| Export presets exclude `audit/*` | 80a44124 | none |

## Rows

Evidence: **run** = a script in `checks.txt`; **probe** = `docs/accessibility/tools/pause_mono_probe.gd`; **still** = measured or looked at on the stills above; **code** = read at d493a7f1, not run. **"same"** means the mark and the evidence are as at 30f9c097 and the run was repeated with the same result.

| Row | Mark | Evidence at d493a7f1 |
| :-- | :-- | :-- |
| C1, C2, C3 | PASS (same) | run: `remap_test` 147 |
| C4 | PASS (same) | run: `restart_check` save and check |
| C5 | PASS (same) | run: `hud_check` 8931 |
| C6 | PASS (same) | run: `hold_toggle_test` 88 |
| C7, C9, C10 | PASS (same) | run: `strike_hub_test` 63; `fast_settle_test` 22 (the new switch is off) |
| C8 | PASS (same) | run: `charge_test` 97; `hud_check` (the two rows listed) |
| C11 | PASS (same) | run: `hub_test` 60; code: `data/input/layouts.json` `simple-pad` |
| C12 | UNPROVEN (same) | person: tester sheet A1 |
| C13 | **FAIL** (same) | code: `data/director/interrupts.json` `brawl` on; no hold-to-flurry in `sim/`, `ui/` or `data/`. Fast-settle (above) is a strike-stick matter and does not touch flurries |
| C14 | PASS (same) | run: `hud_check` (hidden-row rows, including Hit pause: `ui/data/settings.json` `hidden`, `hud_check` asserts it) |
| C15 | PASS (same) | run: `dev_keys_check` 54; code: `dev_keys` false |
| P1 | PASS (same) | probe (keyboard P); code: pad Start and Escape in `render/core/main.gd` |
| P2 | PASS (same) | code: `main.gd`, `ui_hud.request_quit` |
| P3, P4 | PASS (same) | run: `hud_check` (the dropped-pad and focus rows) |
| P5 | PASS (same) | probe: intro and mid-match, 0 failed. Finisher and struggle: code only |
| P6 | PASS (same) | run: `restart_check` quits from the pause menu; `report_pad_walk` 11 steps, pad only |
| V1 | PASS (same) | run: `text_size_check` 2702 |
| V2, V3 | PASS (same) | run: `screen_sweep` at 1280x720 and 1280x800: 24 states each, smallest text 14 px, nothing off screen |
| V4 | UNPROVEN (same) | person: A2 |
| V5 | PASS (re-measured) | still: on ten match stills the plate names read 8.9:1 or better, CHARGE 8.9, the CPU tag 10.8, captions 11.7, the teaching chip 11.7. The numbers are higher than at 30f9c097 because the stills are different frames, not because the colours moved: `ui_plate.gd` and `ui_hints.gd` roles are untouched but for the network tag. Code: scrims at `SCRIM_ALPHA` (full ink holds 4.9:1 over pure white) |
| V6 | PASS (same) | run: `hud_check` (colour-vision rows) |
| V7 | PASS (re-checked on one frame) | still: grey version of one match frame at noon: Grist's light top and mid-grey head against Loupe's dark hair and dark top. Four frames were checked at 30f9c097; the fighters' colours are not among the changed files |
| V8 | PASS (same) | run: `hud_check` (marker rows); code: `minimal_hud` on |
| V9 | N/A (same) | code: `minimal_hud` on |
| V10 | UNPROVEN (same; line numbers moved) | person: A3. Code: no colour carries wear or stance: `anim_fighter.gd` `_wear_motion` (5795) and `_wound_limbs` (5821); `look.gd` `GUARD_ARC_ON` and `STANCE_BADGE_ON` false (870, 877); run: `anim_check` passed |
| M1 | PASS (same) | code: `reduce_flashing` default on; run: `hud_check` (the locked rows and the new network line). Friends' builds lock it on (RL-358): only a package record shows that |
| M2 | PASS (same) | run: `hud_check` (notice rows) |
| M3 | PASS (same) | run: `dev_keys_check` |
| M4 | PASS (same) | code: `main.gd` `_shake` scales by the setting, so 0 is none |
| M5 | PASS (same) | code; run: `anim_check`, `hud_check` |
| M6 | PASS (same) | code; run: `restart_check` (the choices stay) |
| M7 | N/A (same) | ruling: `hit-pause-ruling.md` |
| H1 | N/A (same) | code: `live_barks.json` `enabled: false` (RL-355) |
| H2, H3 | PASS (same) | run: `hud_check` (caption rows); still: "Grist: cry of pain" at the bottom edge on seven of ten frames |
| H4 | PASS (same) | run: `restart_check` (the volume stays after a restart) |
| H5 | PASS (same) | probe: mono on and off at the master bus. Not heard by a person |
| H6 | UNPROVEN (same) | person: A4 |
| H7 | **MISSING** (same; wording moved) | code: `answer_alert` still false. Its split-screen part is **now on main** (9712622f, 7dec3a94; `hud_check` "beam alert split" rows pass) and does not switch the alert on |
| H8 | PASS (same) | run: `haptics_test` 80 (the option off plans nothing) |
| U1 | PASS (same) | run: `difficulty_check` |
| U2 | PASS (same) | code; run: `hud_check` |
| U3 | PASS (same) | run: `hud_check`; still: the compact legend and the teaching chip |
| U4 | MISSING (same) | code: `ui/data/modes.json` practice is `coming` |

## Count

**50 rows: 40 pass, 1 fail, 2 missing, 4 unproven, 3 not applicable. No mark changed since 30f9c097.** The rows whose words or evidence changed, named: **V5** (re-measured on new stills), **V7** (re-checked on one frame), **V10** (line numbers moved by Animation's pass), **H7** (its split-screen part has landed; still off), **M1 and M2** (a network match now holds Reduce flashing on; not in the package), **C7 and C10** (the off-by-default fast-settle switch; one new test). All other rows were re-run with the same result.

RL-356's required set (P1 to P6, M1 to M4, C15, V5, C8) is all PASS.

## Watch (not a mark)

- **The snap's sounds have no caption.** With the gravity well on (Orb's trial build only) the dart and the miss are sounds that say something happened, and `docs/audio/snap-sounds.md` says "Captions: none added". With the well off, as on main and in a friends' package, no snap sound plays, so H2 and H6 stand. The day the well is switched on for anyone who plays with sound off, UI and Audio add captions (or list them in `docs/ui/sound-captions.md` with what shows them instead) and H2 and H6 are marked again. Owner: UI, Audio, via the EP.
- Camera's two calm switches (`reducedPanCap`, `reducedLayoutCalm`) are off on main. When they land they serve M5 and M6; nothing to mark until then.

## What still keeps G20 red

| What | Rows | Owner |
| :-- | :-- | :-- |
| No record on a candidate's own release package in `docs/accessibility/runs/<sha>/` (RL-356 (e)); a friends' package of d493a7f1 does not exist yet (G8) | all | Tools (the package), then Accessibility (the marking: M1 and M2 in locked form, C14, C15, V8, V9, H1, H7) |
| Said in plain words before play, not fixed: on the tester sheet | C13, H7, U4 | C13 Controls and Encounter (Orb first); H7 UI (Orb's answers, Legal's edge-line ruling); U4 UI, Encounter, Game Design |
| Asked on the tester sheet; a person's answer | C12 (A1), V4 (A2), V10 (A3), H6 (A4) | QA (the sheet), the testers |
