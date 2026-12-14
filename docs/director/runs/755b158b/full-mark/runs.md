# full-mark: runs

Encounter, 2026-12-13. Old: `20c679aa0` plus only the new check rows. New: `755b158ba` plus `full-mark.patch` (no file under `sim/` or `data/` differs between the two commits). One Godot process at a time, below normal priority, headless, through `tools/godot-run.sh`, a fresh data folder each run. "Orb's state" is `node tools/orb-state.mjs` on a scratch copy, 26 keys.

## The bug, then the fix

`grab_charge_check -- --quick`

| Tree | Rows that passed | Failed |
| :--- | ---: | ---: |
| Old, main's data | 45 | 6, the new ones |
| New, main's data | 51 | 0 |
| Old, Orb's state | | 8: the 6 new ones, and 2 that are red there either way |
| New, Orb's state | | 2, the same 2 |

The two that are red in Orb's state: the row that says the switch is off on main, and "a charge in place paid at the first flash and handed into a brawl". stick-charge repairs both. In Orb's state the scratch copies also name `"horde": false`, which stick-charge adds too; without it the check plays a Pile-On.

## Computer matches, old against new

Two minutes each, the gameplay hash every 300 ticks, compared with `cmp`.

| Data | Matches | Hashes | Result |
| :--- | ---: | ---: | :--- |
| Main's | 4 | 96 | Identical |
| Orb's state | 4 | 96 | Identical |
| Orb's state, Hard | 8 | 192 | Identical |

Counted in the 12 matches in Orb's state: charges that outlived a brawl 0, charges let go and flying 0, marks left on 0. Charges begun in the 8 Hard matches: 20 (not counted in the first 4). The counter's control, one staged match where the bug happens: 1 mark left on in the old tree, 0 in the new. A second counter, for a brawl reading a mark left on, stayed at 0 in that control, so it was blind and isn't used here.

## Gates on the new tree

All exit 0, no script errors, no failures.

- **Main's data:** grab_charge_check `--ci`, stick_check, stick_lunge_check, a_press_check, arrive_check, driver_check, flight_strike_check, press_answers_check, refusal_reasons_check, strike_stages_check, reads_check, Audio's brawl_check, rollback_check (`--setup=trial`, 2 seeds, 900 ticks, lan and p120), replay_xproc_check.
- **determinism** (`render/tools/determinism.gd`, main's data): passed, 2 seeds of 5,400 ticks, the same final state at 60 Hz, 144 Hz and with jitter as with the sim alone. 436 s.
- **Orb's state:** stick_check.

**Not finished:** loader_check, which I queued by mistake. It takes about 40 minutes, is due to be retired, and was stopped at my 15-minute limit with no result.

**Parity:** not run here. The EP runs it in the landing gate.
