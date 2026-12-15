# Beam struggle rumble: two stale test files, and pulses that never reached the pad

Controls, 2026-12-13. Parked. Built and run on 40c31e218; both patches still apply on 8ffa4ac8d (checked with `git apply --check`, not re-run). Two patches, both in Controls' own paths, no grant. Either can land without the other; they were run together.

| Patch | sha1 | What it is |
|---|---|---|
| `orb-state-rows.patch` | 981039977338daa6efa5bd288c3065f8fd727143 | Test files only: `haptics_test` and `grab_charge_rumble_test` set their own switches |
| `struggle-gap.patch` | 2a6508c786bb336a3f5ef507d076eaa5784af8a4 | The fix: `sim/input/haptics.gd`, new rows in `beam_trial_rumble_test`, two doc notes |

## The question: `haptics_test` fails 6 rows in Orb's state

**The six rows are stale.** They state the mapping with the beam trial off, and Orb's copy has it on, where a caught surge is `struggle_catch` and the pulse is felt. They now turn the trial off themselves; the trial's mapping has its own test, which already passed. `grab_charge_rumble_test` also failed 4 rows in Orb's state (not in the brief): a Pile-On pack took the lunge, so its live match now says `horde: false`.

## The same look found a real fault

Real struggles through the live director, each cue and event handed to `SimHaptics` as the host does, on a tick clock (`runs/40c31e21/beam-rumble-gap/struggle-trace.txt`). The cause is the 80 ms gap between pulses on one pad: the struggle's pulses arrive 1 to 4 ticks apart.

| Traced, dropped of asked | Orb's state (trial on) | Main (trial off) | With the fix |
|---|---|---|---|
| The loser's end (`struggle_lose`) | 7 of 7 | 10 of 10 | 0 |
| "He is pushing against you" (`struggle_pushed`) | 81 of 96 | 61 of 186 | 0 |
| Your own tick (`struggle_push`: count-in press with the trial on) | 32 of 39 | 61 of 186 | 0 |
| The beat (`struggle_beat`) | 13 of 196 | none sent | 0 |

The launch's knock on the same tick as the end was dropped too, so the loser felt nothing but the last beat. The caught surge and the hum were not affected.

**The fix.** `struggle_lose` overrides the gap. `struggle_beat`, `struggle_pushed` and `struggle_push` get a new flag, `follows`: asked for inside the gap, they start when it ends (at most 80 ms late) instead of being dropped. `struggle_push` is also quiet, so an early count-in press does not shut out the beat. No data, host or sim change.

**Limits.** A push that follows your own catch trims the last 20 ms of the catch's tail. A surge of your own 5 to 7 ticks after the pulse, while you hold, is cut short when the hum starts (as today). **Not tried on a pad**, and `main.gd` itself was not run: the trace copies its gap clock.

## Tests

`runs/40c31e21/beam-rumble-gap/suite.txt`, all 53 scripts in `sim/input/test/`, one Godot at a time, both patches.

- **Main's data:** 4,649 checks, 0 failed. Two scripts did not finish inside the 500 s limit at below-normal priority: `b_no_beam_layouts_test` and `mash_probe`. Neither uses haptics; not re-run.
- `beam_trial_rumble_test` 39/0, `haptics_test` 81/0, `grab_charge_rumble_test` 32/0, in Orb's state.
- **Control:** the new rows on main's `haptics.gd`: 9 failed.
- Determinism lint ok; content screen 0 hits; both patches LF. The held `warn-behind` and `w12-target-actions` patches still apply on top (on 40c31e218).

## Seen in the sweep, not diagnosed

In Orb's state, 11 more scripts fail that pass on main's data: `b_no_beam_test`, `beam_aim_test`, `dash_handover_test`, `fast_settle_test`, `hub_test`, `impact_haptics_test`, `quick_read_test`, `stray_beams_input_test`, `t1_latency_test`, `target_tap_test`, `touch_glue_test` (and the same two did not finish, `mash_probe` printing 3 failed rows first). Some show Pile-On packs in the way; `target_tap_test`'s one row asserts its switch is off. The rest are unread, so none is called stale yet.

## For Tools (`orb-state-d`)

With `orb-state-rows.patch` landed, `haptics_test`, `beam_trial_rumble_test` and `grab_charge_rumble_test` under `sim/input/test/` pass in Orb's full state and can join the job. The other input scripts are not ready for it.
