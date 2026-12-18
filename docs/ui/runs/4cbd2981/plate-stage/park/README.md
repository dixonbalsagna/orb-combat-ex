# plate-stage: a Pile-On seat's plate says WEARING DOWN, then NEARLY BEATEN (UI, 2026-12-18)

Game Design's rulings of 18 December section 8, on Encounter's down warning (`d8e5fd627`: `DirHorde.stage(P)`, a pure read). Legal RL-413's condition for the Pile-On page is that the plate shows these words.

| Patch | sha1 | Files |
| :--- | :--- | :--- |
| `plate-stage.patch` | 77ca4828a7f7 | UI's: `ui/core/ui_fighter_model.gd`, `ui_event_hub.gd`, `ui_sim_bridge.gd`, `ui/widgets/ui_plate.gd`, `ui/hud/ui_hud.gd`, `ui/demo/hud_demo.gd`, `ui/data/terms.json`, `features.json`, the two pseudo twins, `ui/tools/hud_check.gd`, `docs/ui/hud-spec.md` (section 101). No grant |

## What a player sees (in a Pile-On, on their own plate)
- **Over a quarter of the body left:** nothing (the body shows the wear).
- **A quarter or less: WEARING DOWN**, in words, in the plate's ink, with no mark of its own and no pulse, on the name row after the YOU tag.
- **Last legs: NEARLY BEATEN**, with the brink's mark and words, steady.
- A cut in and a cut out, no fade; nothing is drawn on a fighter. It follows the stage, not the cues, so a rest's refill or a partner getting up takes the word down.
- New word: `state.worn` "WEARING DOWN" (the caption's own words in capitals; Game Design ruled it, Legal's condition names it).
- Switch: `horde_plate_stage` (on). Off, the plate does not read the stage.

## How it is read
`UiSimBridge._horde_stage`: for the two seats, in a Pile-On, with the switch on, `DirHorde.stage(S.fighters[i])` (0 over half, 1 half or less, 2 a quarter or less, 3 last legs). It writes nothing and sizes nothing (UI never writes the sim). `horde_stage` joins the model and the plate layer's signature, so the plate redraws only when the stage changes.

## Pictures (look gate; the HUD demo, no fighters, 1280 by 800; `img/`)
`plate-as-it-was.png`, `plate-wearing-down.png`, `plate-nearly-beaten.png`: the first plate at stage 0, 2 and 3 (`?worn=2|3` in the demo).

## Limits (said plainly)
- **WEARING DOWN is left out where the words do not fit the name row** (a long fighter name, a narrow window, the Larger text step); it has no fallback row because the pips' row has no room. NEARLY BEATEN keeps its old fallback to the pips' row. The check holds the words at 1280 by 720, 1280 by 800 and 1920 by 1080 at Normal text.
- Only the shipped (minimal) plate says WEARING DOWN; the full plate of the older rules has NEARLY BEATEN from the brink's code and no worn words.
- The grace (`DirHorde.graceLeft`) is not used: nothing on the plate needs it.

## Checks
- **hud_check 9242 checks, 0 failed in the plain tree.** text_size_check 2702, 0 failed. New row `_plate_stage_rules` (1): the plate's words at each stage with the switch on and off at three windows, the bridge's read at 60, 40, 20 and 0 per cent of the body, a refill, and a plain match.
- **The Pile-On pair of `frame_cost_check`** (900 frames, savings off against on): 7 checks, 0 failed in the plain tree and in Orb's state (the whole check is too slow on this crowded PC to finish; the CI run is the full proof).
- Data job (CI's 41 steps, scratch tree with no .git): identical results on main and on the patched tree. validate.js 0 errors.
- **Orb state, full hud_check: no verdict yet.** The run was still going after 30 minutes (the plain run takes 8); the same happened to every full Orb-state run on this head, with and without UI's patches. It will be added here if it ends.
