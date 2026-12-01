# Accessibility checklist (gate G20, friends' package)

Accessibility and Localization. Written 2026-11-29 against main **31e7813d**. A2 job 11 (`docs/ep/reviews/A2-sprint.md`). Replaces the "still to write" note in `audit-2026-10-28.md`.

## How to mark it

- **main** column: what main does. **Read from the code and data only: no script was run and nothing was played.** First marked at 31e7813d. On 2026-11-30, at 23aa0098, rows C6, C14, C15, P4, V8, V9, M3, H1 and U3 were marked again, at c7fe144f rows C5, C14, V1, V2, V8 and H4, and on 2026-12-01 at 54bda7af (captions) rows C14, H1, H2, H3, H6 and H7; the rest stand as first read.
  - **PASS** = built, and found in the code.
  - **FAIL** = something is there and it does not do the job.
  - **MISSING** = not there.
  - **N/A** = the thing it adjusts is not in the build, and its setting is not listed.
  - **UNPROVEN** = only a screen, ears or a person can tell. It counts as not passed until the candidate record says otherwise.
- **cand.** column: filled in on the candidate, with the record's folder.
- **Settings** means: pause (**P**, or **Start** on a pad) then Settings, or Settings from the start menu. Rows named below are the words on screen.
- **Scripts** run as `bash tools/godot-run.sh --headless --path . --script res://<path>`. `restart_check` and `report_pad_walk` run as their file headers say. Of the scripts named here only `restart_check` and `text_size_check` run in CI, so the others need a run for the candidate record. I have not read CI's results.
- Not covered here: the flashing readings (gates G4, G5, G21), phones (parked, ADR 0011), languages (`l10n-plan.md`), screen reading aloud (not planned for this package).

## 1. Controls

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| C1 | Remap the keyboard | Settings → Controls → Remap controls (`ui/core/ui_remap_model.gd`) | Rebind Light to another key, press it in a match: he strikes. `sim/input/test/remap_test.gd` | PASS | |
| C2 | Remap a pad | Same, with the pad | Rebind Light to another button; same result. `remap_test.gd` | PASS | |
| C3 | Remap player two separately | Remap player 2's controls (shown with two players) | Change P2's Light; P1's is unchanged | PASS | |
| C4 | Choices survive closing the game | `user://` saves | `ui/tools/restart_check.gd`, both phases | PASS | |
| C5 | Prompts show the player's real buttons and keys | Hints, how to play, the teaching line (`docs/controls/prompt-glyphs.md`, `docs/ui/keyboard-words.md`) | After C1, press F1: the new key is shown. On a keyboard the beam teaching line and the legend name keys, not pad buttons | PASS | |
| C6 | Hold or toggle: guard, energy, power, manoeuvre, charging | Settings → Controls, the "hold or toggle" rows. Transform's row is not listed while forms are off | Set Guard to Toggle, tap guard: he stays guarding until a second tap. `sim/input/test/hold_toggle_test.gd` | PASS | |
| C7 | Strike stick: hold or toggle | Controls → Strike style | Toggle: push the strike stick to charge, push again to throw. `strike_hub_test.gd` | PASS | |
| C8 | Charged face-button blows without holding | Latched charge, Charges off (written, but hidden while `three_strengths` is off) | Look for the rows in Settings → Controls: they are not listed | FAIL | |
| C9 | Swap hands | Controls → Hand layout: Swapped | Move is on the other stick, strikes on the first. `strike_hub_test.gd` | PASS | |
| C10 | Strike without a second stick | Controls → Controller has a second stick (off), or Strike on the D-pad | With it off, a D-pad direction strikes | PASS | |
| C11 | A simpler layout | Controls → Controller layout: Simple | The legend shows the short set; the game picks heavy, mode and specials | PASS | |
| C12 | A whole match with one hand | Any mix of C9 to C11 | A person finishes a match one-handed, each hand in turn | UNPROVEN | |
| C13 | No outcome needs fast mashing | Beam struggle (Beam struggle push), flurries | A person wins and loses a struggle tapping at about three a second | UNPROVEN | |
| C14 | No setting is listed that does nothing | `docs/ui/settings-hidden-rows.md` | Open every Settings section: Sound tags on lines, Brace style, the ring rows, Place names, Info flashes, Transform hold or toggle, Show recipe, Keep tutorial hints up, Unlock all cosmetics, Music volume (while music is off) and (on PC) the touch rows are not listed | PASS | |
| C15 | One slip of a key cannot restart or change the match | `render/core/main.gd` `dev_keys_on`; `dev_keys` is false on main | In a release export press **N**, **T**, **Y**, **F2 to F4**, **F6 to F11** and **Alt** combinations: nothing happens. `render/tools/dev_keys_check.gd`. A debug export, or a build with `dev_keys` on, still has them | PASS | |

## 2. Pausing

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| P1 | Pause from keyboard or pad in a match | P; pad Start | Press mid-fight: the fight freezes, the menu opens; Resume carries on | PASS | |
| P2 | Escape also stops the fight | Desktop only | Press **Escape**: the pause menu opens on "Close the game?"; answer no | PASS | |
| P3 | A dropped controller pauses | `ui_hud.pad_dropped` | Unplug a playing pad: a card holds the match until a press | PASS | |
| P4 | Switching away pauses | `ui/hud/ui_hud.gd` `focus_lost` (`docs/ui/focus-pause.md`) | Alt-Tab mid-fight against the computer: the pause card is up when you come back; press Resume. `ui/tools/hud_check.gd`, the focus rows. Not meant for online or replays | PASS | |
| P5 | Pause during the intro, a finisher and a struggle | Same keys | Press P in each: it freezes and resumes cleanly (in the intro a press also skips it) | UNPROVEN | |
| P6 | Settings, how to play and Quit from the pause menu, pad only | Pause menu | Walk it with the pad alone. `ui/tools/report_pad_walk.gd` covers the report panel | PASS | |

## 3. Seeing

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| V1 | Bigger text | Settings → Accessibility → Text size: Normal, Large, Larger | Choose Larger: menus and HUD grow, nothing ends in "...", Launch camera's help included. `ui/tools/text_size_check.gd` (in CI) | PASS | |
| V2 | Menus readable at 1280x720 | All menus | `text_size_check.gd` (Settings and the start menu fit at every step, 720 included); `screen_sweep.gd -- --size=1280x720`; a still of each menu, read by eye | UNPROVEN | |
| V3 | Menus readable on a Deck (1280x800) | All menus | `screen_sweep.gd -- --size=1280x800`: no text under 12 px. UI reports none, on the demo build, not the game (`docs/ui/screen-sweep.md`) | UNPROVEN | |
| V4 | Readable on the real Deck screen | A friend's Deck | They read the start menu, Settings and the HUD at arm's length | UNPROVEN | |
| V5 | Text contrast over the 3D | HUD and menus | A measured ratio of 4.5:1 or better for each text role, on the brightest and darkest scenery. No measure or target exists | MISSING | |
| V6 | Colour-blind presets | Accessibility → Color-blind mode: off, protan, deutan, tritan | Choose each: wear, stance, mood and fighter colours change. `ui/tools/hud_check.gd` | PASS | |
| V7 | No cue by colour alone | Every HUD mark | Stills in grey: stances, wear and the two fighters still tell apart | UNPROVEN | |
| V8 | Find your own fighter when off screen | Display → Mark my fighter (default Always) | Fly far apart: an arrow in your color at the edge points to your fighter, and the help says so. No marker is drawn over a fighter (ADR 0010); telling the two apart on screen is V7 | PASS | |
| V9 | Thicker damage rings | Damage ring thickness; Always show damage rings (not listed while `minimal_hud` is on) | No damage ring is drawn, so there is nothing to thicken. How well damage reads without rings is part of V7 | N/A | |

## 4. Motion and flashing

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| M1 | Reduce flashing is on for a new player | Accessibility → Reduce flashing (default on) | Start with an empty save: the row reads on | PASS | |
| M2 | The flashing notice comes first and can be read again | Start of game; Accessibility → Flashing effects notice | Nothing runs until a button on it is pressed; Read opens it again. `hud_check.gd` | PASS | |
| M3 | No control turns flashing effects up unasked | The developer keys (see C15) | In the package these keys do nothing. In a dev build, those that change flashing are refused while Reduce flashing is on or locked. `dev_keys_check.gd` | PASS | |
| M4 | Camera shake can be lowered to none | Camera → Camera shake, 0 to 10 (default 2) | Set 0: a hit does not shake the picture | PASS | |
| M5 | Reduced motion | Accessibility → Reduced motion | On: no flicker or shrinking rings, the split changes in one step, shake capped | PASS | |
| M6 | Calmer camera choices | Camera → Panel cut-ins (off), Launch camera, Camera zoom | Each changes what it says | PASS | |
| M7 | Hit pause can be reduced | `hitstop_scale` is saved but hidden: nothing reads it | Look for the row: not listed | MISSING | |

## 5. Hearing

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| H1 | Spoken or shouted lines are shown as text | `data/narrative/live_barks.json` has `enabled: false`; the Sound tags on lines row is not listed while it is. Grunts are H2 | Play a match: no spoken line ever appears. There is no voice acting either | MISSING | |
| H2 | Grunts, effort sounds and heavy sounds captioned | Settings → Accessibility → Captions (off by default); `ui/data/sound_captions.json` (`docs/ui/sound-captions.md`) | On, sound off: a heavy hit and a cry are named, with the fighter's name for the cry. At most two sounds at once, so a less urgent one can be dropped; light and medium hits have none by design. `ui/tools/hud_check.gd`, the captions rows. Record: `docs/ui/runs/54bda7af/captions/` | PASS | |
| H3 | Captions name key moments | Same Captions row (it was Cue captions; saved choice kept) | On: a knock-out, a beam charging and fired (with the side when off screen), a struggle and an open launch are named at the bottom edge, clear of the fighters | PASS | |
| H4 | Volume controls | Sound → Master, Effects, Voice (Music volume appears when music is on) | Set each to 0%: it is silent. `restart_check.gd` covers that volume stays | PASS | |
| H5 | Mono sound | Sound → Mono sound | On: a sound from one side is in both ears (with headphones) | UNPROVEN | |
| H6 | Play with the sound off | The whole match, Captions on | A person plays muted and misses nothing they need, an incoming beam included | UNPROVEN | |
| H7 | A visual warning for an incoming beam | The designed alert, Beam alerts section (hidden: `answer_alert` is off) | Settings shows no Beam alerts rows. In part only: with Captions on, a charging and a fired beam are named in text (H3); nothing is on by default and nothing shows the chance to answer | MISSING | |
| H8 | Vibration can be turned off | Accessibility → Vibration | Off: no rumble from anything (all of it goes through this switch) | PASS | |

## 6. Understanding

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| U1 | Choose how hard the computer is | Start menu, "Against the computer" | Pick Easy, then Hard. `ui/tools/difficulty_check.gd` | PASS | |
| U2 | How to play, any time | F1, or pause → How to play | It opens and the fight waits | PASS | |
| U3 | The controls legend can stay up | Settings → Controls → Control hints: Always. (Keep tutorial hints up is not listed: there is no guided first match yet) | Choose Always: the full legend stays through the match | PASS | |
| U4 | A place to try things without being hit | Start menu, Practice | The row reads "coming" | MISSING | |

## What to route: every FAIL and MISSING

Sizes as in the A2 page: S about 0.25M tokens, M 1.2M, L 4M.

| ID | Line | Owner | Size |
| :-- | :-- | :-- | :-- |
| C8 | Bring back Latched charge and Charges off if a held button charges in this build; if none does, say so and close the row | Controls, then UI | S to M |
| H1 | Turn the fighters' lines on, shown as text, or accept that the package has none | Narrative, Encounter | M |
| H7 | The incoming-beam alert (designed in `docs/ui/beam-answer-alert.md`); Captions already name a charging beam | UI, Encounter; VFX and Audio for their parts | L |
| V5 | Set a contrast target per text role and measure it | UI, Art | M |
| M7 | Make something read Hit pause, then show the row | Rendering, Simulation | S |
| U4 | Practice mode (already on the start menu as "coming") | UI, Encounter, Game Design | L |

Small wording fix with no row of its own: the Vibration help still says it buzzes only for "you can transform"; it now switches off every rumble (UI, S).

Also small: Captions is off by default and is only in Settings, so a player who cannot hear must find it there; a box on the start menu would help (UI, S).

Also small: How to play shows a keyboard player no Beam row (`docs/ui/keyboard-words.md`, rows 7 and 8; the wording is ready) (UI, S).

To keep for later: when brace goes live, a pad needs a default brace button before "Button only" is offered (`swing-motion.md`).

## Before the record is taken

- Mark it on the **candidate's own package**, not on main: the package may flip switches (`testers_package`, `lock_reduce_flashing`, `dev_keys`, `minimal_hud`, `brace_live`, `answer_alert`, live barks), and rows C14, C15, V8, V9, H1, H7 and M1 to M3 depend on them. It must also be a release export: a debug export has the developer keys.
- UNPROVEN rows need a person: C12, C13, P5, V4, V7, H5, H6. Orb, Orb 2 and the friends' sheet are the likely hands. V2 and V3 need only the two scripts and stills on the real game.
- Stills wanted from UI (through the EP): Settings (each section) and the start menu at 1280x720 and 1280x800; the HUD in each colour-blind preset.
