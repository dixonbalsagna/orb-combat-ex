# calm-ground-on: the calm-ground trial switched on

**RETIRED 2026-12-20 (the EP's call): never landed.** G4's last open reading is Camera's opening pace, not the ground or the windows; the calm levers that landed are HEAT_CALM, SPREAD_CALM, CRATER_CALM_S and CHAR_CALM.

Rendering, 2026-12-05. This is the switch-only park the EP asked for if calm-ground won the G4 first trial. On today's main it won the one trial window that still fails. **Turning it on changes the default look**, because Reduce flashing is on by default. So it needs Orb's yes, with a picture, before it lands.

## What it is

`calm-ground-on.patch` (1 line, sha1 af74155d, `render/core/look.gd`) sets `RenderLook.CALM_GROUND_TRIAL` to true.

It goes on top of `../calm-ground-trial/calm-ground-trial.patch` (51baed3c), which carries the code with the switch off. The two land together, in that order, and both apply on d493a7f1.

The trial acts only under Reduce flashing: calmer ground bands and a narrower value range for the ground. With Reduce flashing off, the picture is the same frame for frame.

## Why it won (record: `docs/rendering/runs/d493a7f1/g4-first-trial.txt`)

| Window, Reduce flashing | Main d493a7f1 | Camera's option 0 | Option 0 + calm-ground |
| :-- | :-- | :-- | :-- |
| ai-RIVAL-REFERENCE-15 1266-1356 | 1, PASS | 1, PASS (no frame changes) | 1, PASS |
| ai-PROTAGONIST-REFERENCE-8 711-787 | 1.5, PASS | 1.5, PASS | 1.5, PASS |
| ai-PROTAGONIST-REFERENCE-13 2428-2539 | **4, FAIL** | 4, FAIL (no frame changes) | **2, PASS** |

- **ai-PROTAGONIST-13:** the gain is calm-ground's alone. Option 0 doesn't act there.
- **The other two windows** no longer fail on main. Windows 5 and 6 changed those fights after Tools' readings, so they say nothing about F now.
- **Option 0** acted only in ai-PROTAGONIST-8, and it didn't change the count.

## The look cost (unchanged from the trial)

The ground under Reduce flashing goes darker and muddier: sand to muddy ochre, grey city ground to slate, pale cliffs to olive-grey. The hills lose their lit facets at dusk.

Pictures:
- `../calm-ground-trial/img/ground-main-vs-trial.png`: crops with no fighters.
- `docs/rendering/img/g4-first-trial/`: this trial's stills. They show the fighters, so the folder is git-ignored.

Orb rejects a washed-out default (`docs/ep/taste.md`). This isn't washed out, but it is a large change to the default look.

## Checks

- **Normal mode:** 0 frames differ in two windows, with this and both pan-cap switches on.
- **Render checks:** Rendering's 15 checks on d493a7f1 + both patches (the switch on), one at a time, below-normal priority, a fresh data folder. All exit 0 with no FAIL lines, and no script or shader errors.
