# Parked: the stick clicks, the D-pad's taunts and Up, and Escape off every button

Controls, 2026-12-19, on the EP's briefs of the same day (Orb's layout 1; rulings-2026-12-19 sections 8 and 9.6). **Built and gated on a copy of main fb9e342c0**; `git apply --check` is clean on 1ed932815 (no file these touch has moved). Records: `docs/controls/runs/fb9e342c/target-clicks/`. The page: `docs/controls/target-actions.md` (in the main patch).

## The patches (`git -c core.autocrlf=false apply --whitespace=nowarn`; 0 CR; **land the main one with the schema grant and the UI one**)

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `w13-target-clicks.patch` | Controls | `data/input/` (actions, layouts, timing), `sim/input/` (input_data, layout, hub, haptics, intent, remap, swap; two new tests, the old ones brought to the rulings), `docs/controls/target-actions.md` | e00a7ed9d48cfe1cdbd12139346e49dc39f11e26 |
| `grant-tools-schema-clicks.patch` | **Tools (a grant)** | `clickBindings`, `tauntBindings`, `viewBindings`; `switches.targetClicks`, `dpadTaunts`, `partnerView`; `target.clickStickMax` | d3144f0616cb4929eafde8b9f707a39a376da792 |
| `needs-ui.patch` | **UI (their test)** | `ui/tools/hud_check.gd`: no Escape row in the legend or in Remap (9 checks fail without it) | 8fe500be4255e5557a608aa0f5864403317e1718 |
| `needs-netcode.patch` | **Netcode** | `predictWord` keeps bit 30 (the auto-target level); two `word_check` rows | 7f8f188728d736c0fe7cdd0d7de2f5e5b1196dc7 |

## Re-parked 2026-12-19, late (the EP; Narrative and Game Design)

- **"Head for partner" has no Remap row** (`remap.gd` `HIDDEN`): it is the parked partner flight, which is not built. Its keys and record value stay in the data. UI needs no label for `target_partner`.
- **Owed to Simulation's ring work (rulings section 9.7):** Up now swings and locks the shared ring, which is sim state, so its tap and hold must reach the input record for rollback. `take_view_events()` serves the partner strip and is fine to land, since nothing in the sim reads Up yet. The field asked for: `partnerRing` (`docs/controls/ask-simulation-record.md`).
- **Auto-target off** (section 8.4) is written into `target-actions.md`; Encounter builds it. **LB with LT** is ruled: the dodge out of guard and nothing more, as built.
- Tests after the change: `target_actions_test` 358, `target_clicks_test` 92, `remap_test`, `dpad_test`, `strike_hub_test`, on this park and on the stack with `w14`; data job 41 of 41; the whole stack applies on 92a93c18f. Records: `docs/controls/runs/92a93c18/repark/`.

## What is behind a switch, and what is not

| Change | Switch | With it on |
| :--- | :--- | :--- |
| L3 next target, R3 nearest, both auto-target on or off; keys for the last two | `targetClicks` (off) | the sim reads nothing yet (Encounter) |
| D-pad left, right, down: three taunts; keys | `dpadTaunts` (off) | **do not switch on before Encounter's wiring**: `DirBrawl` reads any non-zero `special` as the driver |
| D-pad up: the partner view, tap and short hold; a key | `partnerView` (off) | the hub reports it (`take_view_events`); Camera and the strip do not listen yet |
| **Escape is no button** | **none: it takes effect on landing** | the Simple pad's R3, the keys C, X and Quote, and LB with LT together (the old vanish) send nothing; no Remap row; a saved binding is dropped |
| The D-pad carries no target action | none (the old bindings were behind `targetActions`, off) | previous, partner and call have no pad button; Remap rows with the clicks on |

## How it is carried

- Clicks: `targetCmd` 2 (next) and 5 (nearest); auto off is the level `targetManual` (bit 30).
- Taunts: `SimIntent.special` 4, 5, 6 (first word; unused until now, so no new bits and they work with the right stick off).
- The view press: **not in the record at all**, as the ruling asks.
- The record's `escape` field stays: it is in `SimHash`'s list, so removing it moves the golden. No control writes it but the parked touch swipe.

## Behaviour worth knowing

- A click acts when let go, or a tenth of a second after the press if held, so the other click can join it. R3 is ignored while the attack stick is pushed past about a third.
- The brace button gives up L3 when the clicks are on (the LB flick stays; a player on the button form of the brace keeps L3 and has no next-target click until they give it a button).
- Up: let go before the hold line (`tapHold.holdStart`) is a tap; reaching it is one hold. A lock, and Up cancelling it, are Camera's state.
- A pad that strikes on the D-pad: Back held and a direction for the taunts and the view.
- Left-handed swap: the clicks follow the sticks; taunts and view go to the face buttons.

## Gates (every new switch off)

| Gate | Result |
| :--- | :--- |
| Data job (41 steps) | 41 rc 0 |
| `sim/input/test/*_test.gd` (56 scripts) | all pass (new: `target_clicks_test` 93, `dpad_test` 110) |
| `ui/tools/hud_check.gd` with `needs-ui.patch` | 9,242 checks, 0 failed (9 fail without it, all expecting an Escape row) |
| `word_check`, `transport_check` | 646 checks, 0 failed; pass |
| `rollback_check` 1200 ticks, delay auto; negative control | PASS, 9 sessions, 21,600 hash comparisons; 14 breaks caught |
| `desync_check`; negative control | 18 runs matched; 10 breaks caught |
| `replay_xproc_check`; negative control | 6 replays pass; 4 of 4 breaks caught |
| `parity.gd` | golden check passed |
| `golden.gd` regenerated | **same as main** |

Not run: the render gates (nothing drawn changes), the host with a switch on, a real pad.

## NEEDS FROM EP

- **Tools:** the schema grant. **UI:** `needs-ui.patch`, and labels for the new actions (`target_nearest`, `target_auto`, `taunt_1` to `taunt_3`, `partner_view`) with an "Auto-target: On / Off" row per player (`hub.auto_target_of`, greyed in a one-on-one). **Netcode:** `needs-netcode.patch`.
- **Rendering (host):** `hub.set_target_clicks_live(<more than one enemy>)` at match start; `hub.set_auto_target(on, slot)` for the settings row; drain `hub.take_view_events()` once a tick to the camera and the strip.
- **Encounter:** read `targetCmd` and `targetManual` (what auto off means is ruled, section 8.4). The taunt is `SimIntent.taunt` once `w14-escape-retire` lands (without it, `special` 4 to 6): read `taunt`, with the shared count.
- **Camera:** the lead and the lock from the view events. **Animation, Narrative, Audio:** three taunt looks and voices.
- **Parked on top of this:** the `escape` field removed and `taunt` added (`docs/controls/pending/w14-escape-retire/`).

## RISKS

- **Escape's removal is live on landing** (no switch), as ruled. Pile-On's one job for it, letting the target go, is now flying past the leash.
- No real pad has tried the clicks or Up. Steering wobble on an L3 click is unmeasured; the 0.1 s click wait and the 0.35 flick guard are guesses.
- The keys are first picks (one player: Z, B for the clicks; 1, 2, 3, 4 for taunts and view; shared keyboard and swapped in the page).

## NEXT

Frozen until the EP confirms the commit.
