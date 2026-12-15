# computer-sees: runs

Encounter, 2026-12-14 to 2026-12-15.

**The tree:** main `a9fec23b4`, plus charge-chase's two files, plus `computer-sees.patch` and `grant-tools.patch`. The tree's change was checked against the four park files, line for line. "Orb's state" is the same tree after `tools/orb-state.mjs` (26 keys), which turns `grabCharge` on. All four files apply in order on `04cfa6272`.

**How it ran:** one Godot process at a time, below normal priority, headless, with a fresh data folder each run.

## The rows, alone

The computer-sees rows of `grab_charge_check`, run on their own:

- **The first run: 12 of 13.** "Medium, always answering: the stick let go in a brawl" was hurt in 4 tries of 11. The computer decided on the very tick the stick reached stage 2, before the game marked it reached and full. It chose a grab, and a full charge beats a grab.
- **The fix:** a stick counts as seen only once the game shows stage 2 (`_seeStage`).
- **After the fix: 13 of 13.**

## Five faults put back, each caught

| Fault | Rows that fail |
| :--- | ---: |
| Easy sees every charge | 1 (16 of 24 answered) |
| The stick is seen before stage 2 | 1 (12 of 12) |
| The two hands are counted together | 2 |
| Outside a brawl, a charge is never seen | 3 |
| Medium answers with Hard's mix | 4 |

## All pass

| Check | Data |
| :--- | :--- |
| `grab_charge_check -- --ci` (728 s) | Main's |
| `grab_charge_check -- --ci --trial` (714 s) | Orb's state |
| `stick_check` | Both |
| `parity`: the golden check passes | Main's |
| `determinism` passes | Main's |
| `replay_xproc_check`: 6 replays from 2 recording processes, each played in a fresh process | Main's |
| `fights_check -- --ci` | Main's |
| `rollback_check --setup=trial`, with and without the right stick: 2 sessions, 120 confirmed-tick hash comparisons each, 0 failures | Trial setup |
| `beam_trial_check -- --ci` | Main's |
| `horde_check`: 288 checks, 0 failed | Main's |
| `flight_strike_check`, `strike_stages_check`, `arrive_check`, `stick_lunge_check`, `full_send_check` | Main's |

## Computer matches in Orb's state

Two computers, seeds 21 to 28, to the end of the match or 12 minutes. "Before" is the same tree with the two computer-sees files taken back out. The probe is `marks.gd.txt`.

| Level | Before: mean (range) | Now: mean (range) |
| :--- | :--- | :--- |
| Medium | 7.23 min (5.63 to 9.45) | 7.23 min (5.63 to 9.45): every match the same, to the hash |
| Hard | 8.87 min (7.51 to 10.92) | 9.47 min (8.13 to 10.58) |

- **At Hard the matches run 7% longer.** The Hard computer now sees the other one's charges: 81 charges begun, against 69 before.
- **At Medium the computers charged 10 times in 8 matches,** and none of those charges came out differently.
- **No match reached 12 minutes.**
