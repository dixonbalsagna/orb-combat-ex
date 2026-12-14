# charge-causes: runs

Encounter, 2026-12-13. Old: `86d8c2384` plus stick-charge's second version, whose `sim/director` and `qa/godot` files are the same as `2e039c831`'s. New: the same plus `charge-causes.patch` and `grant-qa.patch`. One Godot process at a time, below normal priority, headless, through `tools/godot-run.sh`, a fresh data folder each run. "Orb's state" is `node tools/orb-state.mjs` on a scratch copy, 26 keys.

## The rows

| Check | Data | Result |
| :--- | :--- | :--- |
| The new rows alone (lost charges, the hand-over tick) | Main's | 95 pass |
| `grab_charge_check -- --ci` | Main's | Pass |
| `grab_charge_check -- --ci --trial` | Orb's state | Pass |
| `stick_check` | Main's | Pass |

B let go on the tick the rival's brawl takes it, then one tick later: 55.2 and 55.2 under the first flash, 76.7 and 78.3 between it and full, 92.1 and 92.1 at full. Against the rival's flight strike both land nothing at all three stages, and both end "brawl zip": charge-chase is for that.

**The old behaviour,** from the third fault below: the first of each pair lands 0.

## Five faults put back, one at a time

| Fault | Rows that fail |
| :--- | ---: |
| A launch sends 3, lost, where it should send 2 | 4 |
| A planted stick request is left to say "late" or "cancel" | 20 |
| B has to be down on the hand-over tick | 6 |
| Every stagger is the rival's | 12 |
| A charge stopped on its way in says nothing | 21 |

## Computer matches, old against new

6 of two minutes on main's data and 8 on Hard in Orb's state: the gameplay hash every 300 ticks, all identical.

## Other checks, new tree

- **Main's data, all pass:** flight_strike, strike_stages, stick_lunge, a_press, driver, arrive, press_answers, refusal_reasons, reads, beam_trial `--ci`, fights `--ci`, replay_xproc, rollback on the trial setup with and without the right stick, Audio's `brawl_check`, Controls' `charge_lost_test`.
- **Orb's state:** `stick_check` passes.

**When they ran:** one line changed after most of these, so that the player's own press ending a planted stick charge is named. The new rows, `grab_charge_check` both ways, `stick_check`, `stick_lunge_check` and the right-stick rollback ran again after it. The rest, and the computer matches, didn't.

## QA's scripted match

`qa/godot/charge_players.gd -- 1 1 --place=plain --level=easy`, Orb's state, the script as QA had it that evening.

| | The stick | B |
| :--- | ---: | ---: |
| Charges begun | 156 | 45 |
| A beam | 3 | 3 |
| Launch | 3 | 1 |
| "Gone with no word from the sim" | 31 | 0 |

The 31 were traced one by one. In each, the player's own press had started a planned exchange: 26 heavies and 1 light against an evasive rival, 3 heavies against an escaping one, 1 against one standing neutral. 29 were counted within 7 ticks of the press. None had charged.

## Not run

`parity`, `determinism`, `horde_check`, `anim_check`, VFX's and the HUD's checks. Nobody has looked at a picture or listened.
