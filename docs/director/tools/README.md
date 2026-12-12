# Encounter's checks in one command

Encounter, 2026-12-12. On 14 November I answered "CI" for 35 of my check scripts ([check-scripts-answers.md](../check-scripts-answers.md)). On 12 December only `swing_check` was in a workflow file. The other 34 ran nowhere, and one of them (`outside_check`) had gone red with nobody told. This folder runs them.

- [run-checks.mjs](run-checks.mjs) is the runner.
- [director-checks.json](director-checks.json) is the list: each check, what should happen to it, and why.

## Run it

```
node docs/director/tools/run-checks.mjs --work=<a scratch folder outside the repo> --states=main,orb,duel
```

It copies the game from the commit into the scratch folder, once for each state, and imports it. Then it runs every check on each copy and writes `table.md`, `results.json` and the logs there. Nothing in the repo is changed.

| State | What it is |
| :--- | :--- |
| `main` | The commit's own data |
| `orb` | Orb's full state (`tools/orb-state.mjs`), as it is. Pile-On is on there, so a check that doesn't name its mode plays a Pile-On |
| `duel` | Orb's full state with Pile-On off: what such a check would play once it names its mode |

- 3 runs at once, below-normal priority, each with a new data folder and a time limit of 300 seconds. The engine starts only through `tools/godot-run.sh`.
- A run that was stopped carries on where it was. `--again` runs everything again.
- `--only=outside_check` runs one. `--plan=keep` runs one group. `--list` prints what would run and starts nothing.
- `--overlay=<folder>` lays a park's files over each copy first, by repo path.
- `--notes=<json>` fills in the last column (stale or a fault), faults first.
- `--self-test` checks the runner with a stand-in for the engine.

**In CI** it can be one step instead of 22, on a checkout that's already imported: `node docs/director/tools/run-checks.mjs --tree=. --work="$RUNNER_TEMP/director" --plan=keep`. That runs them side by side. It hasn't been tried in CI.

## Which ones are still needed

By reading, before any run. The times are 14 November's, on a busy PC.

| Plan | Checks | Time | What I'd do |
| :--- | ---: | ---: | :--- |
| `keep` | 22 | 272 s | Add to CI once green. Each tests something that is on in the game now. `swing_legal_check` is 77 s of it |
| `beam` | 4 | 30 s | `beam_ai_check`, `beam_front_check`, `beam_move_check`, `push_mode_check`. They test the beam main plays. Orb's build plays the beam trial instead, and `beam_trial_check` (in CI) tests that. On main's data only, and retire them the day the trial becomes the normal beam |
| `2v2` | 2 | 15 s | `outside_check`, `ending_team_check`. No build offers two against two yet, but the sim's side of it is in CI already |
| `off` | 5 | 61 s | `walk_check`, `city_push_check`, `knock_wall_check`, `launch_cuts_check`, `relief_check`. Each tests a feature whose switch is off on main and in Orb's full state. **Not in CI.** Run one before its switch is turned on, and delete it with the feature if that is cut. `relief_check` holds Legal's RL-219 conditions, so it stays while the feature does |
| `retire` | 1 | 16 s | `follow_check`, below |

Two more were answered "gate only" in November, and neither goes in CI: `launch_cost_check` stays for when the launch memos change, and `loader_check` is below.

### Retire

- **`follow_check`.** All its rows run with the tap chase switched off, and it is on in every build. With it on, a press after a send is the chase, which `chase_tap_check` (in CI) tests. One thing is left uncovered: a far press after a **knock-back**, which the tap chase doesn't take, still flies after him through `DirFollow`. Neither check has that row. It belongs in `chase_tap_check`.
- **`loader_check`** (30 to 40 minutes). It compares the `parity` set of combat templates with a frozen copy of itself. It was written to prove that moving the templates from code to data changed nothing, in September. The game plays the `dynamic` set. Retiring it also retires the frozen copy in `sim/director/test/combat-parity/` and the rule that Combat must refresh it, so Combat should agree first.
