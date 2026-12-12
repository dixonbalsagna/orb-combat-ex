# Parked: the 33 other checks name their mode and stage themselves, and follow_check retires

Encounter, 2026-12-12, on `d5f05a9b7`. Only check scripts in `sim/director/tools/`, all mine. No game code changes, so nothing a player sees changes and the golden can't move.

    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/director-checks/director-checks.patch

`../outside-check/` is separate, and either can go first. Three edited files are not in the patch and belong in the same commit: `docs/director/tools/run-checks.mjs`, `director-checks.json` and `README.md`.

## No game faults

Every red row in the 34 was the check's own setup. The table, with the reason for each, is [table.md](../../runs/06562e3bf/director-checks/table.md).

| What was stale | Checks | What I did |
| :--- | :--- | :--- |
| They named no mode, so in Orb's full state they played a Pile-On | All 34; 26 of them went red there | Every setup says `"horde": false` |
| The opening World moved on 7 December is on a slope | `arrive_check`, `walk_check`, `driver_check` | The first and last now stand their pair level, above the ground. `walk_check` needs its old buildings, so it asks for the old opening |
| Grab and charge makes a reel 5 ticks longer | `flight_strike_check` | The rival's reel is over before the row asks |
| Their rows are the beam without the beam trial | `beam_ai_check`, `beam_front_check`, `beam_move_check` | They switch the trial off themselves |
| One match's first beam came after 150 seconds | `beam_ai_check` | It looks through eight matches |
| A foe put down got up 0.75 s into a longer hold | `stick_check` | He stays down for the whole hold |
| No verdict line the CI gate can read | `sure_reach_check`, `reads_check` | They end on one |

**Legal's RL-218** (no stick move thrown at a downed foe) is the `stick_check` row. It holds: with the foe really down, nothing is thrown, on main and in Orb's full state.

## follow_check retires

The tap chase replaced what it tested. Its one missing row is now in `chase_tap_check`, which is in CI: a far press within 150 ticks of a knock-back flies after him and lands, a later one is the taunt, and with the follow off it's the taunt.

## Proof

| Run | Result |
| :--- | :--- |
| As they were, 34 checks (outside_check with them) | [table.md](../../runs/06562e3bf/director-checks/table.md). Main's data: 5 not green. Orb's full state: 26. Orb's state with Pile-On off: 10 |
| **With both patches, 33 checks on `d5f05a9b7`** | [table-repaired.md](../../runs/06562e3bf/director-checks/table-repaired.md). **Main's data and Orb's full state: all pass** |
| `chase_tap_check` with its new rows | Passes on both |
| A fault put back for three of the repaired checks, and two for `outside_check` | Each one is noticed: [evidence.txt](../../runs/06562e3bf/director-checks/evidence.txt) |
| Orb's switches put back one at a time | Grab and charge alone gives the `stick_check` and `flight_strike_check` reds, ballistic shots alone `driver_check`'s, the beam trial alone the two beam checks' (same file) |

`arrive_check`, `walk_check`, `beam_ai_check` and the new chase row carry a control of their own, with their feature off.

## CI

Tools' file, so a proposal. One step in a job whose checkout is imported, and the same step in the `orb-state-b` job:

    node docs/director/tools/run-checks.mjs --tree=. --work="$RUNNER_TEMP/director" --plan=keep,beam,2v2

- 28 checks: the five whose features are switched off everywhere stay out.
- The 28 took 677 s of check time on main's data and 733 s in Orb's full state, on a busy PC. Three at once should be about 4 to 5 minutes. Not measured in CI.
- It runs them side by side and prints one table. It exits 1 if any is red, has a script error or has no verdict line.
