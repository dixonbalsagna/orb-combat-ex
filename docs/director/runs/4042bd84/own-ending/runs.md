# Own-ending: the full run, 2026-12-15

Encounter. The park: [pending/own-ending](../../../pending/own-ending/). Every run was headless, one Godot run at a time, through `tools/godot-run.sh` with a fresh data folder each time.

## The copies

Two scratch copies of main 4042bd841 with the stack applied in landing order: charge-chase, computer-sees, hold-is-a-charge, then all five of own-ending's patches (the trial row in).

- **Main's data:** as applied. `validate.js` 0 errors, `trial-switches.mjs --check` passes, `orb-state` self-test passes.
- **Orb's state:** the same, then `node tools/orb-state.mjs <tree>` (29 keys, own-ending's row included, so the switch is on).

Main has moved to 271c6f60e since. The four commits in between touch Camera's checks, QA's notes and docs only. On 271c6f60e the stack applies in the same order, and its 19 files are byte for byte the ones these copies ran.

## Own-ending's own check

| State | Rows | Failed | Time |
| :--- | ---: | ---: | ---: |
| Main's data | 41 | 0 | 146 s |
| Orb's state | 41 | 0 | 158 s |

The same numbers in both:

- B held to full: 200 of 200 end in one draw at 0.35 with no finisher, and the rival holds on in 68 (the row asks 28 to 42 in 100).
- Right stick to its top stage: 200 of 200, holds on in 75.
- The save rows pass for both: in a save, gone after a restore to before the blow, back hash and all when the ticks run again.
- The slow motion: 0.601 s of fight time, alone and in both fights of two against two, and the partner's fight never slows.
- Over a network, 200 ms line: 4 matches land of up to 8, 2 missed (the rival had leaned out of reach), both PCs agree on all.
- The winner leaves with the charge full, 4 times: the computer's finisher starts in all 4 on both PCs.

### Planted faults (main's data, one at a time, the file put back after each)

| Fault | Rows that fail |
| :--- | ---: |
| The computer ends matches this way too | 2 |
| The held-to-full mark never reaches the ending | 17 |
| The state never says whose K.O. was one | 14 |
| An own ending slows as long as any K.O. | 3 |
| The K.O. stays an own one after the last two are paired | 1 |

## The three check fixes

Only `sim/director/tools/own_ending_check.gd` changed from the first version.

1. **Opening the rival.** The check set the brink flag, and the first blow's `SimWounds.updateStages` cleared it again. It now breaks one brink region (its wear past the last stage, its stage 3) before setting the flag. 22 rows were red from this.
2. **The save row in Orb's state.** The tries ran in `NetSnapshot.take(S).root`, and that copy shares the buildings' columns with `S`. A restore into it never put a building's damage back, so with the landmark swing on the second run of the same ticks drifted at tick 54. The check now keeps a snapshot of the live state and restores `S` itself before each try. Restoring a live state is clean, as a session does it.
3. **The network row.** On seed 2 the computer rival leaned out of reach and the blow met nothing ("MISS: blow meets nothing"). The row now plays up to 8 seeds for 4 that land, and counts the misses in its text.

## Charging and the stick

| Check | Main's data | Orb's state |
| :--- | :--- | :--- |
| grab_charge_check (`--ci` / `--trial`) | 0 failed, 721 s | 0 failed, 751 s |
| stick_check | 0 failed, 51 s | 0 failed, 53 s |

## Gates, main's data

| Gate | Result | Time |
| :--- | :--- | ---: |
| Parity | golden check passed | 707 s |
| Determinism | passed | 356 s |
| Cross-process | 6 replays from 2 recording processes pass: Hard 73ea32118c5d533a, Easy 95bcdab8c4e55050, Medium ea377f00d52091ca | 110 s |
| Fights | 0 failed | 45 s |
| Rollback, twice | 120 hash comparisons each, 0 failures | 45 s, 47 s |
| Beam trial | 0 failed | 290 s |
| Horde | 292 rows, 0 failed | 834 s |
| Flight strike | 0 failed | 62 s |
| Strike stages | 0 failed | 20 s |
| Arrive | 0 failed | 61 s |
| Stick lunge | 0 failed | 18 s |
| Full send | 0 failed | 15 s |

The cross-process hashes differ from main's because `interrupts.json` gains the `ownEnding` block; the golden doesn't move.

## Computer matches in Orb's state

Two computers, seeds 21 to 28, to the end of the match or 12 minutes, with `ownEnding.enabled` on and then off in the data. The probe is computer-sees's `marks.gd.txt` ([its record](../../a9fec23b/computer-sees/runs.md)).

| Level | Charges begun | B lost | On and off |
| :--- | ---: | ---: | :--- |
| Medium | 10 | 0 | Every match the same, to the hash |
| Hard | 81 | 1 | Every match the same, to the hash |

The computer never ends a match this way, so nothing changes for it. The counts match hold-is-a-charge's run.

## UI's HUD check

`hud_check`: 9232 checks, 0 failed, on main's data (519 s) and in Orb's state (539 s).

## Without the trial row

`grant-tools-trial-row.patch` only adds own-ending's row to `tools/trial-switches.json`. My check turns the switch on itself (`DirExchange.setOwnForce`) in both states, and Netcode's line in `net/tools/trial.gd` is only reached for a row in that list. So holding the row back leaves Orb's state as main's is today, with the switch off, and nothing above depends on it.
