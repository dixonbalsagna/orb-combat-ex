# Accessibility checklist (gate G20, friends' package)

Accessibility and Localization. Written 2026-11-29 against main **31e7813d**. A2 job 11 (`docs/ep/reviews/A2-sprint.md`). Replaces the "still to write" note in `audit-2026-10-28.md`.

## How to mark it

- **main** column: what 31e7813d does. **Read from the code and data only: no script was run and nothing was played.**
  - **PASS** = built, and found in the code.
  - **FAIL** = something is there and it does not do the job.
  - **MISSING** = not there.
  - **UNPROVEN** = only a screen, ears or a person can tell. It counts as not passed until the candidate record says otherwise.
- **cand.** column: filled in on the candidate, with the record's folder.
- **Settings** means: pause (**P**, or **Start** on a pad) then Settings, or Settings from the start menu. Rows named below are the words on screen.
- **Scripts** run as `bash tools/godot-run.sh --headless --path . --script res://<path>`. `restart_check` and `report_pad_walk` run as their file headers say. Of the scripts named here only `restart_check` runs in CI, so the others need a run for the candidate record.
- Not covered here: the flashing readings (gates G4, G5, G21), phones (parked, ADR 0011), languages (`l10n-plan.md`), screen reading aloud (not planned for this package).

## 1. Controls

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| C1 | Remap the keyboard | Settings → Controls → Remap controls (`ui/core/ui_remap_model.gd`) | Rebind Light to another key, press it in a match: he strikes. `sim/input/test/remap_test.gd` | PASS | |
| C2 | Remap a pad | Same, with the pad | Rebind Light to another button; same result. `remap_test.gd` | PASS | |
| C3 | Remap player two separately | Remap player 2's controls (shown with two players) | Change P2's Light; P1's is unchanged | PASS | |
| C4 | Choices survive closing the game | `user://` saves | `ui/tools/restart_check.gd`, both phases | PASS | |
| C5 | Prompts show the player's real buttons | Hints, how to play (`docs/controls/prompt-glyphs.md`) | After C1, press F1: the new key is shown | PASS | |
| C6 | Hold or toggle: guard, energy, power, manoeuvre, charging, transform | Settings → Controls, the "hold or toggle" rows | Set Guard to Toggle, tap guard: he stays guarding until a second tap. `sim/input/test/hold_toggle_test.gd` | PASS | |
| C7 | Strike stick: hold or toggle | Controls → Strike style | Toggle: push the strike stick to charge, push again to throw. `strike_hub_test.gd` | PASS | |
| C8 | Charged face-button blows without holding | Latched charge, Charges off (written, but hidden while `three_strengths` is off) | Look for the rows in Settings → Controls: they are not listed | FAIL | |
| C9 | Swap hands | Controls → Hand layout: Swapped | Move is on the other stick, strikes on the first. `strike_hub_test.gd` | PASS | |
| C10 | Strike without a second stick | Controls → Controller has a second stick (off), or Strike on the D-pad | With it off, a D-pad direction strikes | PASS | |
| C11 | A simpler layout | Controls → Controller layout: Simple | The legend shows the short set; the game picks heavy, mode and specials | PASS | |
| C12 | A whole match with one hand | Any mix of C9 to C11 | A person finishes a match one-handed, each hand in turn | UNPROVEN | |
| C13 | No outcome needs fast mashing | Beam struggle (Beam struggle push), flurries | A person wins and loses a struggle tapping at about three a second | UNPROVEN | |
| C14 | No setting is listed that does nothing | Controls → Brace style, while `brace_live` is off; Captions (H1) | Change Brace style: nothing in the match differs | FAIL | |
| C15 | One slip of a key cannot restart or change the match | `render/core/main.gd` key handling | In a match press **N** (new match at once, no question), **T** and **Y** (hand a fighter to or from the computer), **F2 to F4, F6 to F11** and **Alt** combinations (developer switches) | FAIL | |

## 2. Pausing

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| P1 | Pause from keyboard or pad in a match | P; pad Start | Press mid-fight: the fight freezes, the menu opens; Resume carries on | PASS | |
| P2 | Escape also stops the fight | Desktop only | Press **Escape**: the pause menu opens on "Close the game?"; answer no | PASS | |
| P3 | A dropped controller pauses | `ui_hud.pad_dropped` | Unplug a playing pad: a card holds the match until a press | PASS | |
| P4 | Switching away pauses | Window focus lost (`main.gd` `_notification`) | Alt-Tab mid-fight and wait: the fight carries on (held keys are only let go) | MISSING | |
| P5 | Pause during the intro, a finisher and a struggle | Same keys | Press P in each: it freezes and resumes cleanly (in the intro a press also skips it) | UNPROVEN | |
| P6 | Settings, how to play and Quit from the pause menu, pad only | Pause menu | Walk it with the pad alone. `ui/tools/report_pad_walk.gd` covers the report panel | PASS | |

## 3. Seeing

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| V1 | Bigger text | Settings → Accessibility → Text size: Normal, Large, Larger | Choose Larger: menus and HUD grow, nothing ends in "...". `ui/tools/text_size_check.gd` | PASS | |
| V2 | Menus readable at 1280x720 | All menus | `text_size_check.gd` (includes 720); `screen_sweep.gd -- --size=1280x720`; a still of each menu | UNPROVEN | |
| V3 | Menus readable on a Deck (1280x800) | All menus | `screen_sweep.gd -- --size=1280x800`: no text under 12 px. UI reports none, on the demo build, not the game (`docs/ui/screen-sweep.md`) | UNPROVEN | |
| V4 | Readable on the real Deck screen | A friend's Deck | They read the start menu, Settings and the HUD at arm's length | UNPROVEN | |
| V5 | Text contrast over the 3D | HUD and menus | A measured ratio of 4.5:1 or better for each text role, on the brightest and darkest scenery. No measure or target exists | MISSING | |
| V6 | Colour-blind presets | Accessibility → Color-blind mode: off, protan, deutan, tritan | Choose each: wear, stance, mood and fighter colours change. `ui/tools/hud_check.gd` | PASS | |
| V7 | No cue by colour alone | Every HUD mark | Stills in grey: stances, wear and the two fighters still tell apart | UNPROVEN | |
| V8 | Find your own fighter | Display → Mark my fighter (default Always) | The marker sits over your fighter | PASS | |
| V9 | Thicker damage rings | Accessibility → Damage ring thickness; Always show damage rings | Choose thick: rings thicken | PASS | |

## 4. Motion and flashing

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| M1 | Reduce flashing is on for a new player | Accessibility → Reduce flashing (default on) | Start with an empty save: the row reads on | PASS | |
| M2 | The flashing notice comes first and can be read again | Start of game; Accessibility → Flashing effects notice | Nothing runs until a button on it is pressed; Read opens it again. `hud_check.gd` | PASS | |
| M3 | No control turns flashing effects up unasked | F7, F8, Alt keys (see C15) | In the package these keys do nothing | FAIL | |
| M4 | Camera shake can be lowered to none | Camera → Camera shake, 0 to 10 (default 2) | Set 0: a hit does not shake the picture | PASS | |
| M5 | Reduced motion | Accessibility → Reduced motion | On: no flicker or shrinking rings, the split changes in one step, shake capped | PASS | |
| M6 | Calmer camera choices | Camera → Panel cut-ins (off), Launch camera, Camera zoom | Each changes what it says | PASS | |
| M7 | Hit pause can be reduced | `hitstop_scale` is saved but hidden: nothing reads it | Look for the row: not listed | MISSING | |

## 5. Hearing

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| H1 | Spoken or shouted lines are shown as text | Accessibility → Captions; `data/narrative/live_barks.json` has `enabled: false` | Play a match: no line ever appears, so the Captions switch changes nothing | MISSING | |
| H2 | Grunts and effort sounds captioned | Audio's cues | With sound off, a heavy hit shows no caption | MISSING | |
| H3 | Named captions for key moments | Accessibility → Cue captions (default off) | On: a beam struggle and an opening are named at the bottom edge | PASS | |
| H4 | Volume controls | Sound → Master, Effects, Voice | Set each to 0%: it is silent. `restart_check.gd` covers that volume stays | PASS | |
| H5 | Mono sound | Sound → Mono sound | On: a sound from one side is in both ears (with headphones) | UNPROVEN | |
| H6 | Play with the sound off | The whole match | A person plays muted and misses nothing they need, an incoming beam included | UNPROVEN | |
| H7 | A visual warning for an incoming beam | Beam alerts section (hidden: `answer_alert` is off) | Settings shows no Beam alerts rows | MISSING | |
| H8 | Vibration can be turned off | Accessibility → Vibration | Off: no rumble from anything (all of it goes through this switch) | PASS | |

## 6. Understanding

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| U1 | Choose how hard the computer is | Start menu, "Against the computer" | Pick Easy, then Hard. `ui/tools/difficulty_check.gd` | PASS | |
| U2 | How to play, any time | F1, or pause → How to play | It opens and the fight waits | PASS | |
| U3 | Hints can stay on | Accessibility → Keep tutorial hints up; Controls → Control hints | On: hints stay | PASS | |
| U4 | A place to try things without being hit | Start menu, Practice | The row reads "coming" | MISSING | |

## What to route: every FAIL and MISSING

Sizes as in the A2 page: S about 0.25M tokens, M 1.2M, L 4M. "First" marks what I would do before the friends' package.

| ID | Line | Owner | Size |
| :-- | :-- | :-- | :-- |
| C15, M3 | **First.** Turn the developer keys and the one-press N, T, Y off in the package (keep them for Orb's build). One of F7, F8 or the Alt keys can change what flashes, so Legal should know | Rendering (`render/core/main.gd`); Legal told | S |
| P4 | **First.** Open the pause menu when the window loses focus in a local match | Rendering, with UI | S |
| H1 | **First.** Either hide Captions until lines ship, or turn the lines on for the candidate | UI (hide) or Narrative and Encounter (lines) | S (hide), M (lines) |
| C14 | **First.** Hide Brace style while `brace_live` is off. When brace goes live, a pad needs a default brace button before "Button only" is offered (`swing-motion.md`) | UI; Controls later | S |
| C8 | Bring back Latched charge and Charges off if a held button charges in this build; if none does, say so and close the row | Controls, then UI | S to M |
| H2 | A caption tag for the grunts and the heavy sounds | Audio, UI | M |
| H7 | The incoming-beam alert (designed in `docs/ui/beam-answer-alert.md`) | UI, Encounter; VFX and Audio for their parts | L |
| V5 | Set a contrast target per text role and measure it | UI, Art | M |
| M7 | Make something read Hit pause, then show the row | Rendering, Simulation | S |
| U4 | Practice mode (already on the start menu as "coming") | UI, Encounter, Game Design | L |

Small wording fix with no row of its own: the Vibration help still says it buzzes only for "you can transform"; it now switches off every rumble (UI, S).

## Before the record is taken

- Mark it on the **candidate's own package**, not on main: the package may flip switches (`testers_package`, `lock_reduce_flashing`, `brace_live`, `answer_alert`, live barks), and rows C14, H1, H7 and M1 to M3 depend on them.
- UNPROVEN rows need a person: C12, C13, P5, V4, V7, H5, H6. Orb, Orb 2 and the friends' sheet are the likely hands. V2 and V3 need only the two scripts and stills on the real game.
- Stills wanted from UI (through the EP): Settings (each section) and the start menu at 1280x720 and 1280x800; the HUD in each colour-blind preset.
