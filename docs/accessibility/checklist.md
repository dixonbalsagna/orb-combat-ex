# Accessibility checklist (gate G20, friends' package)

Accessibility and Localization. Written 2026-11-29 against main **31e7813d**. A2 job 11 (`docs/ep/reviews/A2-sprint.md`). Replaces the "still to write" note in `audit-2026-10-28.md`.

## How to mark it

- **main** column: what main does. **Read from the code and data, and where a row says so, proven by a headless run or a still; nothing was played by a person.** First marked at 31e7813d. On 2026-11-30, at 23aa0098, rows C6, C14, C15, P4, V8, V9, M3, H1 and U3 were marked again, at c7fe144f rows C5, C14, V1, V2, V8 and H4, on 2026-12-01 at 54bda7af (captions) rows C14, H1, H2, H3, H6 and H7, and on 2026-12-02 at 3c7752c6 rows C8, C13, P5, V2, V3, V5, V7, V10, M7, H5 and H7 (runs and stills: `a2-proof-2026-12-02.md`), and at 13fecd34, by reading only, rows C12, V4, V10, H1 and H6 (`g20-open-rows.md`). **On 2026-12-03 every row was marked again at 30f9c097**, with the evidence for each in `runs/30f9c097/rows.md`. **On 2026-12-06 every row was marked again on the rehearsal candidate d493a7f1** (`runs/d493a7f1/rows.md`): no mark changed, and the rows whose words or evidence did are named there (V5, V7, V10, H7, M1, M2, C7, C10). That is still a re-mark of main's data, not the package record. **On 2026-12-14, at 5df4d468e, row U3 alone went from PASS to FAIL** (`runs/5df4d468e/u3-rows.md`): it had been passed without counting the rows shown.
  - **PASS** = built, and found in the code.
  - **FAIL** = something is there and it does not do the job.
  - **MISSING** = not there.
  - **N/A** = the thing it adjusts is not in the build, and its setting is not listed.
  - **UNPROVEN** = only a screen, ears or a person can tell. It counts as not passed until the candidate record says otherwise.
- **cand.** column: filled in on the candidate, with the record's folder.
- **Settings** means: pause (**P**, or **Start** on a pad) then Settings, or Settings from the start menu. Rows named below are the words on screen.
- **Scripts** run as `bash tools/godot-run.sh --headless --path . --script res://<path>`. `restart_check` and `report_pad_walk` run as their file headers say. Of the scripts named here only `restart_check` and `text_size_check` run in CI. I have not read CI's results.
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
| C8 | Charged face-button blows without holding | Settings → Controls → Latched charge, Charges off (dbf09499). On the Simple layouts they do nothing | Latched charge on: tap Heavy and it charges until the next press. `ui/tools/hud_check.gd` (the rows are listed), `sim/input/test/charge_test.gd` | PASS | |
| C9 | Swap hands | Controls → Hand layout: Swapped | Move is on the other stick, strikes on the first. `strike_hub_test.gd` | PASS | |
| C10 | Strike without a second stick | Controls → Controller has a second stick (off), or Strike on the D-pad | With it off, a D-pad direction strikes | PASS | |
| C11 | A simpler layout | Controls → Controller layout: Simple | The legend shows the short set; the game picks heavy, mode and specials | PASS | |
| C12 | A whole match with one hand | Pad: movement is the left stick and cannot be moved (`data/input/layouts.json` `arena`); the blows are the right-hand face buttons. Keyboard: every key, movement included, can be rebound (`docs/controls/remap.md`) | A person: see tester sheet A1 and `g20-open-rows.md` | UNPROVEN | |
| C13 | No outcome needs fast mashing | Flurries in the brawl (`data/director/interrupts.json` `brawl` on) | A flurry follows the player's taps (6 to 12 ticks apart, 10 to 5 a second) and the faster run wins the exchange. The beam struggle is on a pulse (3 a second) and needs none. Hold to flurry is proposed and not built (`docs/controls/hold-to-flurry.md`) | FAIL | |
| C14 | No setting is listed that does nothing | `docs/ui/settings-hidden-rows.md` | Open every Settings section: Sound tags on lines, Brace style, the ring rows, Place names, Info flashes, Transform hold or toggle, Show recipe, Keep tutorial hints up, Unlock all cosmetics, Music volume (while music is off) and (on PC) the touch rows are not listed | PASS | |
| C15 | One slip of a key cannot restart or change the match | `render/core/main.gd` `dev_keys_on`; `dev_keys` is false on main | In a release export press **N**, **T**, **Y**, **F2 to F4**, **F6 to F11** and **Alt** combinations: nothing happens. `render/tools/dev_keys_check.gd`. A debug export, or a build with `dev_keys` on, still has them | PASS | |

## 2. Pausing

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| P1 | Pause from keyboard or pad in a match | P; pad Start | Press mid-fight: the fight freezes, the menu opens; Resume carries on | PASS | |
| P2 | Escape also stops the fight | Desktop only | Press **Escape**: the pause menu opens on "Close the game?"; answer no | PASS | |
| P3 | A dropped controller pauses | `ui_hud.pad_dropped` | Unplug a playing pad: a card holds the match until a press | PASS | |
| P4 | Switching away pauses | `ui/hud/ui_hud.gd` `focus_lost` (`docs/ui/focus-pause.md`) | Alt-Tab mid-fight against the computer: the pause card is up when you come back; press Resume. `ui/tools/hud_check.gd`, the focus rows. Not meant for online or replays | PASS | |
| P5 | Pause during the intro, a finisher and a struggle | Same keys; the pause is the host's and does not look at what the fight is doing | `docs/accessibility/tools/pause_mono_probe.gd`: during the intro and mid-match the tick does not move and Resume carries on. A finisher and a struggle were not forced; by code the same | PASS | |
| P6 | Settings, how to play and Quit from the pause menu, pad only | Pause menu | Walk it with the pad alone. `ui/tools/report_pad_walk.gd` covers the report panel | PASS | |

## 3. Seeing

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| V1 | Bigger text | Settings → Accessibility → Text size: Normal, Large, Larger | Choose Larger: menus and HUD grow, nothing ends in "...", Launch camera's help included. `ui/tools/text_size_check.gd` (in CI) | PASS | |
| V2 | Menus readable at 1280x720 | All menus | `ui/tools/screen_sweep.gd -- --size=1280x720` (24 states): smallest text 14 px, nothing off screen. `text_size_check.gd` at every step. Stills: `docs/ui/img/a11y/` (this PC) | PASS | |
| V3 | Menus readable on a Deck (1280x800) | All menus | `screen_sweep.gd -- --size=1280x800` (24 states): smallest text 14 px, nothing off screen. The real screen is V4 | PASS | |
| V4 | Readable on the real Deck screen | A friend's Deck. Smallest text is 14 px type at 1280x800 (V3): capitals about 10 px, about 1.7 mm of type on a 7 inch screen | A person: tester sheet A2 | UNPROVEN | |
| V5 | Text contrast over the 3D | HUD and menus (0949300a) | Plate and legend scrims at `SCRIM_ALPHA`; on ten match stills over pale cliffs the least readable plate word, the CPU tag, is 6.6:1 (`runs/30f9c097/rows.md`). Method: `a2-proof-2026-12-02.md` | PASS | |
| V6 | Colour-blind presets | Accessibility → Color-blind mode: off, protan, deutan, tritan | Choose each: wear, stance, mood and fighter colours change. `ui/tools/hud_check.gd` | PASS | |
| V7 | The two fighters tell apart without colour | The fighters on screen | Grey versions of match stills: dark hair and top against light hair and top, in four scenes | PASS | |
| V8 | Find your own fighter when off screen | Display → Mark my fighter (default Always) | Fly far apart: an arrow in your color at the edge points to your fighter, and the help says so. No marker is drawn over a fighter (ADR 0010); telling the two apart on screen is V7 | PASS | |
| V9 | Thicker damage rings | Damage ring thickness; Always show damage rings (not listed while `minimal_hud` is on) | No damage ring is drawn, so there is nothing to thicken. How well damage reads without rings is part of V7 | N/A | |
| V10 | Damage and stance read without colour | No colour carries either: wear is marks (scuffs, bruises, tears, `render/core/damage_look.gd`), a hanging arm, a favoured leg and breathing (`render/anim/anim_fighter.gd` `_wear_motion` 5795 on, at d493a7f1); stance is the pose alone (the head badge and guard arc are off, `render/core/look.gd` 870 and 877) | Whether they can be read is a person's call: tester sheet A3 | UNPROVEN | |

## 4. Motion and flashing

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| M1 | Reduce flashing is on for a new player | Accessibility → Reduce flashing (default on); a locked package holds it on and does not list the row (`lock_reduce_flashing`) | Start with an empty save: the row reads on. In a locked package: the row is not listed and the warning says it cannot be turned off | PASS | |
| M2 | The flashing notice comes first and can be read again | Start of game; Accessibility → Flashing effects notice | Nothing runs until a button on it is pressed; Read opens it again. `hud_check.gd` | PASS | |
| M3 | No control turns flashing effects up unasked | The developer keys (see C15) | In the package these keys do nothing. In a dev build, those that change flashing are refused while Reduce flashing is on or locked. `dev_keys_check.gd` | PASS | |
| M4 | Camera shake can be lowered to none | Camera → Camera shake, 0 to 10 (default 2) | Set 0: a hit does not shake the picture | PASS | |
| M5 | Reduced motion | Accessibility → Reduced motion | On: no flicker or shrinking rings, the split changes in one step, shake capped | PASS | |
| M6 | Calmer camera choices | Camera → Panel cut-ins (off), Launch camera, Camera zoom | Each changes what it says | PASS | |
| M7 | Hit pause can be reduced | The pause is the sim's clock, so it is not a view setting (`hit-pause-ruling.md`) | Ruled: Camera shake, Reduced motion and the camera choices serve the need | N/A | |
| M8 | The partner inset follows Panel cut-ins and Reduce flashing, shows the partner's name as well as their lane colour, and each of its two kinds has a cue sound and a caption of at least 3 s (`partner-inset-read.md`) | Camera, Settings (not built: switch `partnerInset` is off) | Online or LAN in Pile-On with all four Color-blind modes and Larger text: the name fits; Panel cut-ins Off shows none; a refused inset still gives the caption | UNPROVEN | |

## 5. Hearing

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| H1 | Spoken or shouted lines are shown as text | There are none in the build: `data/narrative/live_barks.json` `enabled: false`, no voice acting, and the Sound tags on lines row is not listed. Grunts are H2 | Nothing to show. It becomes a requirement the day lines are switched on | N/A | |
| H2 | Grunts, effort sounds and heavy sounds captioned | Settings → Accessibility → Captions (off by default); `ui/data/sound_captions.json` (`docs/ui/sound-captions.md`) | On, sound off: a heavy hit and a cry are named, with the fighter's name for the cry. At most two sounds at once, so a less urgent one can be dropped; light and medium hits have none by design. `ui/tools/hud_check.gd`, the captions rows. Record: `docs/ui/runs/54bda7af/captions/` | PASS | |
| H3 | Captions name key moments | Same Captions row (it was Cue captions; saved choice kept) | On: a knock-out, a beam charging and fired (with the side when off screen), a struggle and an open launch are named at the bottom edge, clear of the fighters | PASS | |
| H4 | Volume controls | Sound → Master, Effects, Voice (Music volume appears when music is on) | Set each to 0%: it is silent. `restart_check.gd` covers that volume stays | PASS | |
| H5 | Mono sound | Sound → Mono sound | `docs/accessibility/tools/pause_mono_probe.gd`: on puts an enabled stereo effect with pan_pullout 0 on the master bus, off removes it. Not heard by a person | PASS | |
| H6 | Play with the sound off | Captions name what is only heard (`docs/ui/sound-captions.md` lists what has no caption and why); the struggle's beat is also drawn in the beams (`render/vfx/beam_struggle.gd` 7), every second pulse under Reduce flashing (line 12) | A person plays muted: tester sheet A4 | UNPROVEN | |
| H7 | A visual warning for an incoming beam | The designed alert is built and off (`features.json` `answer_alert`; its events are live). Its split-screen part (`beam-alert-split`, 9712622f, and its words 7dec3a94) is on main and does not switch it on | Settings shows no Beam alerts rows. In part only: with Captions on, a charging and a fired beam are named | MISSING | |
| H8 | Vibration can be turned off | Accessibility → Vibration | Off: no rumble from anything (all of it goes through this switch) | PASS | |

## 6. Understanding

| ID | Item | Where | How to test | main | cand. |
| :-- | :-- | :-- | :-- | :-- | :-- |
| U1 | Choose how hard the computer is | Start menu, "Against the computer" | Pick Easy, then Hard. `ui/tools/difficulty_check.gd` | PASS | |
| U2 | How to play, any time | F1, or pause → How to play | It opens and the fight waits | PASS | |
| U3 | The controls legend can stay up | Settings → Controls → Control hints: Always. (Keep tutorial hints up is not listed: there is no guided first match yet) | Choose Always: the full legend stays through the match. **It does not:** the guide shows 6 of a pad's 9 rows at 1280x720, without Energy, Power and Dodge, and 4 of 9 at Large or Larger, without Guard too (`runs/5df4d468e/u3-rows.md`) | FAIL | |
| U4 | A place to try things without being hit | Start menu, Practice | The row reads "coming" | MISSING | |

## Corrective item CD-14, part by part (A-ACCESS-04; Accessibility's read at d493a7f1, 2026-12-06)

CD-14 (`docs/ep/corrective-plan-2026-11-07.md` line 22, owner UI with Accessibility, Controls and Audio, wave 2; done-test "hud_check covers cue captions; no option without a consumer"). Its four parts, as they stand:

| Part | State | Where and which commit | Left, and who owns it |
| :-- | :-- | :-- | :-- |
| 1. Cue captions | **Done** | UI's captions landed in 54bda7af (`ui/data/sound_captions.json`, `docs/ui/sound-captions.md`, the Captions row; rows H2 and H3). `hud_check` covers them (180 caption lines in `ui/tools/hud_check.gd`, 0 failed at d493a7f1). Voices, heavy hits, a beam charging and fired, a struggle, a knock-out and an open launch are named | Nothing for the base game. Watch: the gravity well's snap sounds have none (the well is off on main). UI and Audio, the day the well is switched on for anyone |
| 2. Hit pause wired or removed | **Done by removing the row; the choice is still Orb's** | The Hit pause row is hidden in every build (`ui/data/settings.json` `hidden`, 23aa0098; `hud_check` asserts it, so no dead row is left). The saved option `hitstop_scale` stays in `ui/data/options.json` with no reader. Ruled in `hit-pause-ruling.md`: the pause is the sim's clock (`SimClock.hold`), so it cannot be a view setting (checklist M7, N/A) | Wiring it into the sim changes the state hash and so is Simulation and Engine's, in a window after A2 (GW2), and only on Orb's word; no such word is on record. If Orb wants it hidden for good, UI deletes the saved option. Owner: UI (delete) or Simulation (wire), through the EP |
| 3. brace_key on pads | **Done** | `data/input/layouts.json`: the Arena pad layout binds `brace_key` to L3 (`strikeBindings`, line 140); the keyboard presets bind their own brace keys. 8db493cb (2026-10-31, Controls). `sim/input/test/strike_hub_test.gd` (lines 209 to 238; 63 checks, 0 failed) shows the pad lists the brace button as bound and a conflict names it. "Button only" therefore never strands a pad player | Brace itself is not live (`brace_live` false, the Brace style rows are hidden): nothing is lost to a pad player today. The button must stay bound before brace goes live. Owner: Controls |
| 4. Ship main's fixes with the next pin | **Open; nothing to ship to yet** | The public site is offline (`tools/site.json` `offline: true`) and there is no pin. The fixes of parts 1 to 3 are on main, which is what the friends' package carries (a testers' package is exactly main) | Closes when a package or a pin is cut from a main that has them: d493a7f1 does. Owner: Tools (the package), after Orb's recorded yes (G8) |

Summary for the progress cell: three of four parts are done (captions 54bda7af, Hit pause row hidden 23aa0098, pad brace 8db493cb); the fourth waits on a package or pin that does not exist yet (Tools, after G8); Orb's choice to hide Hit pause for good or wire it later is open. `runs/d493a7f1/rows.md` has the evidence.

## What to route: every FAIL and MISSING

Sizes as in the A2 page: S about 0.25M tokens, M 1.2M, L 4M.

| ID | Line | Owner | Size | Friends' package |
| :-- | :-- | :-- | :-- | :-- |
| C13 | Hold to flurry (a switch, a blow every 10 ticks) | Controls, Encounter; Orb first | M | Can wait; tell testers |
| H7 | Switch the built beam alert on, once Orb answers its default set and caption and Legal rules the edge line's fade | UI; Orb and Legal through the EP | S | Can wait: the beam is on screen and Captions name it |
| U3 | With Control hints on Always (and in the opening of a first match), show every row: let the speaker's portrait sit in the speech panel so the guide gets the column; then the keyboard's last row at 720p Larger | UI | S | **Recommended before**: a new player does not see Dodge |
| U4 | Practice mode (the mode list reads "coming") | UI, Encounter, Game Design | L | Can wait |

Small wording fix with no row of its own: the Vibration help still says it buzzes only for "you can transform"; it now switches off every rumble (UI, S).

Also to watch: the gravity well's snap sounds have no caption (`docs/audio/snap-sounds.md`); the well is off on main, so nothing is heard in a friends' package, but H2 and H6 are marked again the day it is switched on for anyone (UI and Audio).

To keep for later: when brace goes live, a pad needs a default brace button before "Button only" is offered (`swing-motion.md`).

## Lines for the tester sheet (the rows only a person can mark)

- **T1 (C12):** "If you can, play one match with one hand only (remap on a keyboard if you like). Say what you could not reach."
- **T2 (V4):** "On a Steam Deck: can you read the start menu, Settings and the fighters' name plates at arm's length without leaning in? If not, try Settings, Accessibility, Text size."
- **T3 (V10):** "Late in a fight, can you tell who is badly hurt, and whether the other fighter is guarding, dodging or powering up, without relying on colour?"
- **T4 (H6):** "Play one match with the sound off and Captions on. Did anything happen that you would only have known by hearing it?"

## Before the record is taken

- Mark it on the **candidate's own package**, not on main: the package may flip switches (`testers_package`, `lock_reduce_flashing`, `dev_keys`, `minimal_hud`, `brace_live`, `answer_alert`, live barks), and rows C14, C15, V8, V9, H1, H7 and M1 to M3 depend on them. It must also be a release export: a debug export has the developer keys. The friends' builds lock Reduce flashing on (RL-358), so M1 and M2 are marked in their locked form.
- UNPROVEN rows need a person: C12, V4, V10 and H6 (tester lines above). Orb, Orb 2 and the friends are the likely hands.
- Stills in hand: `docs/ui/img/a11y/` (this PC). For the candidate, take the same set from the package.
