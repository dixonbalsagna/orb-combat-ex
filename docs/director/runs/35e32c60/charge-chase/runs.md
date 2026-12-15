# charge-chase: runs

Encounter, 2026-12-13 to 2026-12-15.

**The tree:** main `d21208868` with stick-charge and charge-causes as they landed (`2e039c831`, `35e32c600`), plus `charge-chase.patch` and `grant-tools.patch`. The tree's change was checked against the two park files, line for line. Since `d21208868`, the only other change to those files is Tools' dev-dial cases in `tools/fixtures/cases.json` (`f8baf2013`), which play no part in a match. Both files apply on `04cfa6272`.

**How it ran:** one Godot process at a time, below normal priority, headless, with a fresh data folder each run. It stopped part-way on the 13th so Orb could play, and finished overnight on the 14th to 15th.

## All pass

| Check | Data |
| :--- | :--- |
| The chase's own rows, with every tick from 1 to 30 in the sweeps: 84 | Main's |
| `grab_charge_check -- --ci` (592 s, with other sessions running) | Main's |
| `grab_charge_check -- --ci --trial` (590 s) | Orb's state |
| `stick_check` | Both |
| `flight_strike_check`, `strike_stages_check`, `arrive_check`, `stick_lunge_check`, `full_send_check` | Main's |
| `beam_trial_check -- --ci` (231 s) | Main's |
| `rollback_check --setup=trial`, with and without the right stick: 2 sessions, 120 confirmed-tick hash comparisons each, 0 failures | Trial setup |
| `replay_xproc_check`: 6 replays from 2 recording processes, each played in a fresh process | Main's |
| `fights_check -- --ci` | Main's |
| `parity`: the golden check passes | Main's |
| `determinism` passes | Main's |
| `horde_check`: 288 checks, 0 failed | Main's |

**Computer matches:**
- 6 matches of two minutes on main's data play the same as without the patch.
- 8 matches on Hard in Orb's state, where the computer lets charges go in brawls, also play the same as without the patch: 20 charges begun, none lost, so the chase changed nothing in them.

Tools' `validate.js` and its self-test pass.

## Five faults put back, each caught

| Fault | Rows that fail |
| :--- | ---: |
| A dodge no longer beats it | 40 |
| It always lands full | 2 |
| Its reach is always the full one | 2 |
| One let go on the very tick they leave is lost | 6 |
| It can become a planned exchange | 20 |

**The check has got long.** `grab_charge_check -- --ci` took 259 s before charge-causes and 592 s now, on this PC with other work running. The charge rows may want a check of their own.
