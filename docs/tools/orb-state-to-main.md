# How far Orb's state is from main's default (Tools, 2026-12-21)

For the EP, for the alpha checkpoint. Read only: nothing was changed. Facts from `tools/trial-switches.json`, the data files on main at 43ec37e73 and git history; the conditions were searched for in data comments, owners' docs, ADRs, rulings, Legal and the adding commits.

**Count: 51 trial rows are on in Orb's state and off on main.** That is every row in the list.

| Condition for main | Rows |
| :--- | :--- |
| Written | 25 (20 of them wait on Orb playing, hearing or saying yes: **[Orb]** below) |
| Only a dependency on another switch | 7 |
| **None written** | **19** |

Outside the 51:
- `--lan` also turns on three switches that are off on main: the horde (`fight/horde.json` enabled, which every `pile_*` row needs in order to do anything), the planet dials (`biomes/dials.json` enabled) and play over a network (`ui/data/features.json` lan_play, absent on main, which is off). With them, Orb's state is 54 switches ahead of main.
- `meet` and `walls` are parked rows, not yet in the list. The next copy takes `meet` with walls **off** (below); no condition for main is written for either.

Read with care:
- About half the **written** conditions rest on the friends'-build pages of 9 and 13 December. They are recommendations ("keep", "guessed keep") with no recorded answer from Orb, and their idea that a keep turns a switch on in main has been overtaken: the friend's copy now carries rows while main keeps them off (Legal RL-427).
- "None written" does not mean no gate applies. The look gate (ADR 0010), golden regeneration for gameplay changes and the flash readings hold for every row and are not repeated per row.
- One proposal would settle them together: the stand-in's alpha page (`docs/ep/proposals/alpha-as-orb-means-it-now-2026-12-21.md`, line 116) says the commit of the next copy, once it passes, turns every row it carries on in main in one landing and deletes the rows. It is proposed, not decided.
- `plain_fight` has a technical blocker as well: the golden tool `sim/core/tools/parity.gd` must know the switch before main turns it on.

## By copy (second version, for the EP's ruling: a passed copy's rows all go on in main in one landing)

**Orb's current copy is `790c2477`** (21 December, the newest build in Orb's folder; read from its build record). It **carries 50 of the 51 rows** (53 keys): the table below, under "Carried". The friend list takes walls and meet when Orb's copy does.

### Newer, or not carried

| Row | Why it is not in the copy |
| :--- | :--- |
| `heap_records` | built **off** in `790c2477` (the record reads it back as false). A ground-memo desync with heaps was fixed after that commit (`f25f84dee`). It goes to main only after a copy carries it |
| `meet` | parked (`docs/tools/pending/meet-row`): goes in the next copy, with Simulation's park for meeting without walls |
| `walls` | parked (`docs/tools/pending/walls-row`): **not in the next copy, so the row does not land**: CI's Orb's-state job turns every row on, and would then test walls on while the copy has them off |

### The next copy, as it would be built tonight

**52 rows:** the 51 on main, plus `meet`. Against `790c2477` that adds `meet` and `heap_records` (its desync is fixed on main, `f25f84dee`). Walls stay off (`data/combat/depth.json`, not a row). `--lan` adds the horde, the planet dials and network play; `dev_keys` as before.

With `meet-row` applied and no `walls-row` (a scratch copy of main): the row check passes (52), Orb's state sets and reads back 59 keys of 55 rows with walls off, and the data job passes 46 of 46. So the CI job and a `--trial all` build accept the pairing. Not run: any Godot check of the game with that pairing.

Controls' three rows (`partner_camera`, `target_clicks`, `dpad_taunts`) make it 55 if they land first.

### Carried, but cannot go to main as they stand

| Row | What has to happen first, or in the same landing |
| :--- | :--- |
| **`fight/horde.json` `enabled`** (not a row; every `pile_*` row needs it) | **A network match must follow the host's chosen mode.** Today no network screen picks one: `render/core/main.gd` takes it from this key, so turning it on makes **every network match Pile-On**. **Netcode and UI** (the line is in Rendering's file). Until then it stays off in main |
| `plain_fight` | the golden tool (`sim/core/tools/parity.gd`) must know the switch |
| `crater_cut_only` | it moves 6 of 90 golden rows, and its tilted floor still wants a yes |
| `music` | the AI disclosure must be on wherever music plays; Legal or Tools to confirm the program's words cover it |
| rows that change play | one golden window in the same landing |

### Carried, with no effect until Pile-On is chosen

Every `pile_*` row (and the others that only write `fight/horde.json`). The rows are not blocked: they do nothing in a one-on-one. **But Pile-On cannot be chosen at all unless `fight/horde.json` `enabled` is on**, which is not a row (`--lan` turns it on) and is **blocked, above**. Turning it on leaves the menu's one-on-one as it is (the menu names the mode: `render/core/main.gd`); it also makes any match started without naming the mode (tools, checks, replays) a Pile-On, which `tools/lint-horde-default.mjs` watches for in new scripts.

**What CI says with all 50 on:** the data job passes (46 of 46, run on a scratch branch). The Godot jobs need a runner; that result is added here.

## Carried: the rows

| Row | Switch (under `data/`, except `ui/`) | Added by | Condition for turning it on in main | Owner |
| :--- | :--- | :--- | :--- | :--- |
| `ballistic_shots` | `fight/shots.json` ballistic.enabled | `622f7c09f` 11-28 | What Orb keeps goes into the next golden window. (docs/ep/proposals/combat-overhaul-directive.md:182) **[Orb]** | Simulation |
| `look_profiles` | `look/look.json` enabled | `31e7813d1` 11-29 | Orb judges the look in play (Game Design: wait for that play). (docs/design/friends-build-switches.md:36) **[Orb]** | VFX |
| `beam_trial` | `director/interrupts.json` beamPlays.space.enabled | `b0b6eebf7` 11-29 | Orb wants to see the new beam play first (trial build and clip) before anything lands. (docs/ep/proposals/combat-overhaul-directive.md:219) **[Orb]** | Encounter |
| `grab_charge` | `director/interrupts.json` grabCharge.enabled | `b0b6eebf7` 11-29 | What Orb keeps goes into the next golden window. (docs/ep/proposals/combat-overhaul-directive.md:182) **[Orb]** | Encounter |
| `flee_rules` | `fight/vitals.json` flee.enabled | `31e7813d1` 11-29 | Waits until Orb has judged grab and charges, then Orb's own play; needs ballistic_shots. (docs/design/friends-build-switches.md:23) **[Orb]** | Simulation |
| `brawl_hits` | `audio/data/chunk_cues.json` enabled | `c7fe144ff` 11-30 | Nobody has heard it: Orb judges from the listening clips before it goes on. (docs/audio/brawl-pass.md:3) **[Orb]** | Audio and Music |
| `music` | `audio/data/music.json` enabled | `c7fe144ff` 11-30 | Unheard, and the AI disclosure must be on wherever music plays; Game Design recommends keeping it off. (docs/design/friends-build-switches.md:35) **[Orb]** | Audio and Music |
| `beam_segments` | `fight/beamseg.json` enabled | `23aa0098d` 11-30 | Wait for Orb's play: only Orb can say whether the bending beam reads; needs beam_trial. (docs/design/friends-build-switches.md:21) **[Orb]** | Simulation |
| `well` | `fight/well.json` enabled | `42164288a` 12-02 | Orb plays it first; the default draw waits on the trial's three arms. (docs/design/gravity-well-reading.md:102) **[Orb]** | Simulation |
| `fast_settle` | `input/timing.json` switches.fastSettle | `8de5aeb44` 12-03 | Orb's keep on the friends' build page (recommended keep); a keep turns it on in main. (docs/design/friends-build-switches.md:26) **[Orb]** | Controls |
| `reduced_pan_cap` | `camera/swing.json` pieces.reducedPanCap | `7d7516908` 12-05 | Orb's keep on the friends' page, and the picture (flash) check before main turns it on. (docs/design/friends-build-switches.md:32) **[Orb]** | Camera |
| `reduced_layout_calm` | `camera/swing.json` pieces.reducedLayoutCalm | `50fa6c11d` 12-05 | Orb's keep on the friends' page, and the picture (flash) check before main turns it on. (docs/design/friends-build-switches.md:33) **[Orb]** | Camera |
| `kept_target` | `director/interrupts.json` target.enabled; `input/timing.json` switches.hapticTarget; `camera/swing.json` pieces.hordeTargetFrame; `ui/data/features.json` features.target_tap_live | `b16fc0a3e` 12-09 | Orb's keep, with Pile-On (guessed keep; no answer recorded). (docs/ep/proposals/friends-build-ticks-2026-12-13.md:63) **[Orb]** | Game Design's target spec |
| `pile_on_calm` | `camera/swing.json` pieces.pileOnCalm | `ce732cecd` 12-11 | Orb's keep, with Pile-On (guessed keep, tuning on top; no answer recorded). (docs/ep/proposals/friends-build-ticks-2026-12-13.md:64) **[Orb]** | Camera |
| `planet_map` | `ui/data/features.json` features.planet_map | `7795cf63c` 12-11 | Default on in main waits for Orb's yes. (docs/ui/planet-map.md:5) **[Orb]** | UI |
| `planet_map_over` | `ui/data/features.json` features.planet_map_over | `7795cf63c` 12-11 | Orb's keep on the friends' page (guessed keep; no answer recorded); needs planet_map. (docs/ep/proposals/friends-build-ticks-2026-12-13.md:76) **[Orb]** | UI |
| `roof_send` | `biomes/roof.json` enabled | `e3e708949` 12-11 | Orb's keep, with Pile-On (guessed keep; no answer recorded). (docs/ep/proposals/friends-build-ticks-2026-12-13.md:65) **[Orb]** | Game Design |
| `pack_landing` | `biomes/packland.json` enabled | `e3e708949` 12-11 | Orb's keep, with Pile-On (guessed keep; no answer recorded). (docs/ep/proposals/friends-build-ticks-2026-12-13.md:66) **[Orb]** | Game Design |
| `fall_flight` | `fight/horde.json` flight.enabled | `525085a05` 12-11 | Waits with Pile-On itself; goes in at the pace Orb settles on. (docs/ep/proposals/friends-build-ticks-2026-12-13.md:67) **[Orb]** | Game Design |
| `crater_cut_only` | `biomes/craters.json` globe.cutOnly | `8c12fde3a` 12-18 | Needs the look gate on slopes and Orb's or Game Design's yes on the tilted floor; turning it on moves 6 of 90 golden rows. (docs/world/crater-new-base.md:46) **[Orb]** | World |
| `landmark_swing` | `director/swing.json` landmark.enabled | `31e7813d1` 11-29 | Off until World's place list and the look gate are in. (data/director/swing.json:35) | Encounter |
| `pile_on_teaching` | `ui/data/features.json` features.pile_on_teaching | `65275a508` 12-18 | Legal RL-413: plate shows WEARING DOWN and NEARLY BEATEN; QA proves every sentence; behind-you line static. Commit 65275a508 says met. (docs/legal/review-log.md:442) | UI |
| `plain_fight` | `director/plain_fight.json` enabled | `d40787bd8` 12-18 | Trial in Orb's copy, then main with new goldens; the golden tool (parity.gd) must know the switch first (park README:70). (docs/design/rulings-2026-12-18.md:62) | Game Design |
| `pile_energy` | `fight/horde.json` energyOnFall.enabled | `ff7ef3276` 12-20 | Data note: off until Orb answers; the 20 December rulings say Orb's own ask has answered it. (data/fight/horde.json:108) | Game Design |
| `aura_pick` | `ui/data/features.json` features.aura_pick | `a37b0e39f` 12-21 | Off until a fight draws the chosen look and QA checks the card's sentence (QA passed it 21 December; picture not seen). (docs/ui/aura-step.md:38) | UI |
| `calm_sweep` | `camera/swing.json` pieces.calmSweep | `07d28a60c` 12-17 | Acts on one player's calm Pile-On picture (pile_on_calm); read from the data note and split_rig.gd, no needs entry. (data/camera/swing.json:23) | Camera |
| `layout_calm_normal` | `camera/swing.json` pieces.layoutCalmNormal | `d1b6d0da8` 12-18 | Acts only where reducedLayoutCalm (reduced_layout_calm) is on. (data/camera/swing.json:29) | Camera |
| `rest_lens` | `fight/horde.json` rest.swing.lens.enabled | `a3615d0af` 12-18 | It is the rest swing's lens (key rest.swing.lens), so it needs rest_swing; no needs entry. (sim/director/swing.gd:1006) | Game Design |
| `pile_juggle` | `fight/horde.json` juggle.enabled | `ff7ef3276` 12-20 | Needs fall_flight, so a broken enemy's place refills while it is juggled. (docs/director/np-trial-rows-2026-12-20.md:10) | Game Design |
| `pile_charge` | `fight/horde.json` charge.enabled | `ff7ef3276` 12-20 | Needs the stick's charge ladder (stick.json strikeStages.enabled), already on in main. (docs/director/np-trial-rows-2026-12-20.md:13) | Game Design |
| `pile_beams` | `fight/horde.json` beams.enabled | `ff7ef3276` 12-20 | Needs beam_trial; without it the beam stays refused. (docs/director/np-trial-rows-2026-12-20.md:14) | Game Design |
| `pile_host_waves` | `fight/horde.json` play.hostWaves | `a37b0e39f` 12-21 | Needs the wave count in the network hello and UI's Waves row for a joiner (both landed, a37b0e39f). (docs/director/np-trial-rows-2026-12-20.md:12) | Game Design |
| `far_flat_out` | `fight/horde.json` play.farFlatOut | `1da5f08cb` 12-15 | **none written** | Game Design |
| `entry_ease` | `fight/horde.json` play.entryEaseTicks | `1da5f08cb` 12-15 | **none written** | Game Design |
| `height_tilt` | `camera/swing.json` pieces.heightTilt | `0633ade2d` 12-17 | **none written** | Camera |
| `rest_swing` | `fight/horde.json` rest.swing.enabled | `6c35f401c` 12-17 | **none written** | Game Design |
| `rear_third` | `fight/horde.json` play.rear.enabled | `77989c68b` 12-17 | **none written** | Game Design |
| `swing_line` | `render/sight-line.json` swingLine | `14f1264bc` 12-18 | **none written** | Rendering |
| `ground_depth` | `render/ground-depth.json` enabled | `fb86105df` 12-18 | **none written** | Rendering |
| `ground_cracks` | `render/ground-cracks.json` enabled | `ae30f951d` 12-18 | **none written** | Rendering |
| `streets_laid` | `render/streets.json` laid | `1d6271642` 12-18 | **none written** | Rendering |
| `ground_scars` | `render/ground-scars.json` enabled | `65c34d355` 12-18 | **none written** | Rendering |
| `place_mask` | `render/places.json` mask2d | `bdefca363` 12-18 | **none written** | Rendering |
| `pile_on_tips` | `fight/horde.json` tip.enabled | `a3615d0af` 12-18 | **none written** | Game Design |
| `down_grace` | `fight/horde.json` down.lastGrace | `d40787bd8` 12-18 | **none written** | Game Design |
| `see_through` | `render/see-through.json` enabled | `9b7183f7f` 12-20 | **none written** | Rendering |
| `crater_bands` | `render/crater-bands.json` enabled | `9b7183f7f` 12-20 | **none written** | Rendering |
| `pile_tough` | `fight/horde.json` toughByWave.enabled | `ff7ef3276` 12-20 | **none written** | Game Design |
| `pile_knock` | `fight/horde.json` knock.enabled | `ff7ef3276` 12-20 | **none written** | Game Design |
| `building_collapse` | `render/collapse.json` enabled | `a37b0e39f` 12-21 | **none written** | Rendering |
