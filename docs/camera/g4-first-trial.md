# G4 first trial: option 0 with Rendering's calm-ground, three clips (Camera, 2026-12-05, main d493a7f1)

This is the EP's brief: does the framing read better with option 0 (`pending/reduced-pan-cap-flight/`) and calm-ground (`docs/rendering/pending/calm-ground-trial/`) together?

## Setup
- **BEFORE:** main d493a7f1, as it ships.
- **AFTER:** d493a7f1 plus calm-ground-trial (128 lines, on through the page word `calmground`) plus option 0, re-applied on d493a7f1 with `rpf_fix.py`. `pieces.reducedPanCap` and `reducedPanCapFlight` are on.
  - Option 0's check, `reduced_pan_cap_check` with its flight rows, passes on that tree (281 checks). The two-fighter ratchet reads 364 against 365.
- **Capture:** web builds, Tools' run-pixels (one capture at a time), 1024x768, both flash modes. The clips are the REFERENCE pairings: `ai-RIVAL-REFERENCE-15`, `ai-PROTAGONIST-REFERENCE-8` and `ai-PROTAGONIST-REFERENCE-13`.
- **Stills:** `docs/camera/img/default-view-stack/g4-trial/` (git-ignored). Frame n is tick skip + n.

## Readings (primary / 15% area; one size, two scales)

| Clip, window (skip, ticks) | Main, reduced | Trial, reduced | Normal mode | Frames that differ, reduced | Frame-to-frame change, reduced |
| :--- | :--- | :--- | :--- | :--- | :--- |
| ai-RIVAL-15, 1266-1356 (1256, 110) | 0.5 / 0.5 PASS | 1 / 1 PASS | identical | **none** | 3.08 → 3.08 |
| ai-PROTAGONIST-8, 711-787 (701, 96) | 1.5 / 2 PASS | 1.5 / 1.5 PASS | identical | 21-96 | 4.61 → 4.31 |
| ai-PROTAGONIST-13, 2428-2539 (2418, 131) | 2.5 / 2.5 PASS | 1.5 / 1.5 PASS | identical | 1-131 | 18.39 → 14.08 |

**All three windows pass on d493a7f1 without the trial.** Window 6 has moved these matches since `docs/tools/g4-plan.md` read them over the line. In ai-RIVAL-15 neither rule engages any more: the two halves are the same pixels, and the reading's 0.5 → 1 is capture noise.

## Look (stills, reduced; normal is identical by design: both act only under Reduce flashing)
- **ai-PROTAGONIST-8:**
  - `p8-reduced-*-t00045`: the framing is the same and the ground is calmer.
  - `t00073`: the trial's held pan leaves the left fighter half off the screen's left edge while the pair spreads in one view; main keeps him well inside. This is option 0's known cost.
- **ai-PROTAGONIST-13:** `p13-reduced-*-t00084` and the rest show the fighters in the same place in both halves, so the camera doesn't change here. The whole drop in change (−23%) is calm-ground's darker, lower-contrast hill.
- **ai-RIVAL-15:** `r15-reduced-*` halves are identical. The rules don't engage, so there is no look gate to take there.

## Verdict, one line a clip
- **ai-RIVAL-15:** no change. Neither rule engages in this window on d493a7f1, which passes without them.
- **ai-PROTAGONIST-8:** the framing reads **worse**. Option 0 cuts a fighter at the screen's edge for a moment; the calmer ground is a small gain.
- **ai-PROTAGONIST-13:** the framing reads **the same** (option 0 doesn't act); calm-ground alone calms the picture.

**The trial does not win on framing, so there is no switch park.** Option 0 stays parked off. The calmer pictures here are calm-ground's, and that is Rendering's call.
