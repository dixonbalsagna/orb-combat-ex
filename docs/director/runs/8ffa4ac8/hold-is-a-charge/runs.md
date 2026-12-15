# hold-is-a-charge: runs

Encounter, 2026-12-15.

**The tree:** main `8ffa4ac8d`, plus charge-chase's two files, computer-sees's two files and `hold-is-a-charge.patch`. The patch was cut from this tree against the other four park files. "Orb's state" is the same tree after `tools/orb-state.mjs` (26 keys), which turns `grabCharge` on. The five files apply in order on `2dab433f0`, alone or after the whole Pile-On speed bundle (Game Design's two, far-flat-out's three, entry-ease's three).

**How it ran:** one Godot process at a time, below normal priority, headless, with a fresh data folder each run.

## The rows, alone

The section 7 rows of `grab_charge_check`, run on their own with 5 tries:

- **The first run: 26 of 28,** in both states. "B held beside a rival who's dodging" and "... who's running": the switch-off control said 3 planned exchanges of 5, where the row wants 5. The rival began its dodge or run on the press's own tick, and on seeds 1 and 3 the game read a plain brawl first. The charge itself was right: 5 of 5 planted.
- **The fix, to the check only:** the rival starts its dodge or run 2 ticks before the press.
- **After the fix: 28 of 28,** in main's data and in Orb's state.
- **At full size, 50 tries a row** (CI runs 10): every row passes in both states (316 s and 318 s). All 50 held presses of each kind charge, and no planned exchange starts.

## Five faults put back, each caught

| Fault | Rows that fail |
| :--- | ---: |
| A held press never waits: the exchange starts at the push, as before | 22 |
| Letting go early loses the press: no exchange starts | 14 |
| The planted charge isn't marked as a brawl's | 2 (held beside a running rival, B and the stick) |
| The opening is lost while the press is read | 4 |
| The buried rival's window runs on while the press is read | 2 |

## All pass

| Check | Data |
| :--- | :--- |
| `grab_charge_check -- --ci` (761 s) | Main's |
| `grab_charge_check -- --ci --trial` (935 s) | Orb's state |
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

Two computers, seeds 21 to 28, to the end of the match or 12 minutes, with the hold in and taken back out. The probe is computer-sees's `marks.gd.txt` ([its record](../../a9fec23b/computer-sees/runs.md)).

| Level | Charges begun | Lost to a stagger or a brawl's end | Hold in against out |
| :--- | ---: | ---: | :--- |
| Medium | 10 | 0 | Every match the same, to the hash |
| Hard | 81 | 1 | Every match the same, to the hash |

The computer never holds beside a rival in a way this reads, so nothing changes for it. Both levels also match computer-sees's own run hash for hash.
