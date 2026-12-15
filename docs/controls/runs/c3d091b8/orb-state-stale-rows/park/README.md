# Out-of-date checks in Orb's state (park, 2026-12-14)

Controls. Nine input scripts fail in Orb's full state (`tools/orb-state.mjs`) for a reason that isn't a fault: the check was written for a duel and Orb's state turns Pile-On on (or fast settle, or the kept target's tap). The patch changes only test files, and only the match each check starts.

`stale-rows.patch` (sha1 a564e272099f927ffe581c5469f00e16106b6f29, 9 files, 0 CR bytes), on main at 5df4d468e:

| Script | Change |
|---|---|
| b_no_beam_test, t1_latency_test, stray_beams_input_test | `su["horde"] = false` before the match |
| beam_aim_test, impact_haptics_test | `"horde": false` in the match's setup |
| hub_test, fast_settle_test | `hub.setup().merged({"horde": false})` |
| quick_read_test | `_sw` pins `fastSettle` off |
| target_tap_test | the "shipped data has it off" row reads the data's own value |

Proof, one Godot at a time, fresh data folder per run: all nine run clean on main's data, and in Orb's state eight run clean. In Orb's state stray_beams_input_test keeps one failure, which is a different matter (see `orb-state-real-faults`). Records: `docs/controls/runs/5df4d468/orb-state-reruns/`.

Not in this park: dash_handover_test and touch_glue_test (one failing row each after Pile-On is off; see the other park).

Lands with the CI job that runs Orb's state, so that job starts from green. No sim, data or shipped file changes.
