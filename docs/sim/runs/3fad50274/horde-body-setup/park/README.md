# horde-body-setup (Simulation, 2026-12-10)

The EP's brief, from Performance's find: a Pile-On body made fresh (`SimHorde.fresh`, every refill and a seat a pad takes for the first
time) got no flee or well state. `SimHorde._bodySetups` never set `f.fle` or `f.wel`, and `fresh()` copies a new fighter's nulls over the
match's. With Orb's trial switches on (`flee_rules`, `well`), `well.tick` (well.gd:154) and `flee.tick` (flee.gd:243) hit a null for every
refilled body on every tick from the first wave (tick 20). The release program is silent. The debug engine prints two SCRIPT ERROR
families every tick. Nothing caught it: horde_check runs with the data's switches (off on main), and Netcode's trial setup
(net/tools/trial.gd) plays one-on-one only.

## Patches (built on 3fad50274; both apply on 4007188e1)

| patch | sha256 (first 8) | owner | what |
|---|---|---|---|
| horde-body-setup.patch | cb73dc19 | Simulation | `sim/core/horde.gd` `_bodySetups`: `f.fle` (wind full, as `SimFlee.setup`) and `f.wel` (as `SimWell.setup`), in newMatch's order; the comment names the new check. New `sim/core/tools/horde_body_check.gd` and its `.uid` |
| grant-tools-ci-horde-body.patch | b0a36fd5 | Tools (grant) | one `.github/workflows/ci.yml` step in godot-sim-b after "Horde build, negative control": the check through `tools/gate.mjs --verdict` (~30 s) |

Apply order: either. They touch different files.

## The check (sim/core/tools/horde_body_check.gd, ~30 s)

- **Row 1, the list.** It reads `sim/core/state.gd`'s Fighter for every `var <field> = null  # ... while S.<name>On`. Those are the switches a body holds state for. Today there are 8: brk brake, fle flee, wel well, kik kick, form forms, fd forms, flt flight, hd horde. Each one's setup key must turn it on, or it is named in KEY_OF. A switch added later with a body field is turned on and compared here without anyone editing the check.
- **Row 2, every switch on.**
  - Each refill made fresh equals a new match's place, two objects deep (horde_check's reading 3 compare): 130 refills, the first 12 compared.
  - Seat 1's first body (a pad joining at tick 40) equals a new match's seat.
  - On every tick, every body holds each state a new match's place holds.
- **Row 3, Orb's trial.** Every trial switch is turned on the way `net/tools/trial.gd` does it, plus the kept target, in a Pile-On (seed 11, 3600 ticks, places falling 45 ticks after they come in; 159 refills).
  - Every body holds its state on every tick.
  - Every refill's wind starts full.
- **CI.** It runs through gate.mjs `--verdict`, so any SCRIPT ERROR line, or a run that stops before its verdict, fails it.

## Proof (scratch exports of 3fad50274; APPDATA isolated; records docs/sim/runs/3fad50274/horde-body-setup/)

| run | fixed tree | main + the check only (negative control) |
|---|---|---|
| horde_body_check, CI line | 12 checks, 0 failed, 0 SCRIPT ERROR, 28 s | 5 failed (refills, seat, ticks short 2380 and 3580, wind 0 of 159), 18,790 SCRIPT ERROR lines (5,958 + 5 at well.gd:154 `ext`; 12,821 + 5 at flee.gd:243 `winded`), gate fails |
| horde_check (Encounter) | 224 checks, 0 failed | |
| horde_build_check + negative control | 0 failed, both | |
| horde_gates --jump-row + negative control | 0 failed, both | |
| horde_lone_check | 0 failed | |
| load_split + negative control | ok, 3 of 3 breaks caught | |
| determinism lint, two-fighter ratchet (331 of 365), fighter-specific ratchet (0), check-workflows, ci-budgets | ok | |
| golden, cold | main's file byte for byte, sha256 ad8cf006 | |

**Golden.** It doesn't move. `_bodySetups` runs only in a Pile-On, and with the switches off (main) both lines give null, as before. No certification is needed.

## The sweep (every set-up a fighter gets in newMatch, against `_bodySetups`)

- **Switches with a body's state.**
  - brake, kick, forms (form and fd), flight, act (v2, assists), style, stance: already there.
  - flee and well: missing, fixed here.
- **Trial rows with no body state of the sim's.**
  - ballistic_shots and beam_segments: the state's shots and beams.
  - fast_settle: the input layer, before the intent.
- **Director-side trial rows.** beam_trial, grab_charge, landmark_swing and kept_target keep a body's state in `f.act.dirI`. `_bodySetups` already gives that a new ActState, and its owners size it on use.
- **Not a switch, listed only.** `SimBoons.apply` (the setup's `boons` and `startTier`) is per body. A seat made fresh would drop a boon or start tier. No setup plays a Pile-On with boons today. If the campaign ever does, whether a first-joining seat keeps its boon is a design question.

## What the fix changes in Orb's trial build (Pile-On only; main is unchanged)

- **The well.** It runs without error. In a Pile-On it reads no other body (`SimWell._other` is -1 for every slot: "no well in the first size"), so every zone stays OUT with no draw. Nothing changes to see.
- **The flee rules.** They now run on the places: wind spends and rests, and a place could give the flee cues and feed lines.
  - The records' flee probe ran the Pile-On as it plays, with Orb's trial switches on: seeds 11 and 12, a minute each, to wave 2, about 118 refills each.
  - A place's wind never fell below 86.7 of 100: 0 winded ticks, and 0 flee cues or feed lines from any body.
  - The same run without the fix gives the same refills and place ticks, plus 24,055 SCRIPT ERROR lines.
  - Nothing changes to see. If Pile-On ever wants pack bodies that never tire, that is a design ruling, and one line in flee.
