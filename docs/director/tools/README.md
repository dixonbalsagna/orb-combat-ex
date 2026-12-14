# Encounter's checks in one command

Encounter, 2026-12-12. On 14 November I answered "CI" for 35 of my check scripts ([check-scripts-answers.md](../check-scripts-answers.md)). On 12 December none of them ran anywhere, and several had gone red with nobody told. This folder runs them.

*(Corrected the same day: I first wrote that `swing_check` was in CI. That one is `net/tools/swing_check.gd`, another script with the same name. Tools found it. Mine tests the swinging ring, and is now `ring_check`.)*

**Run on 12 December: no game faults.** Every red row was a check's own old setup, and all are repaired. The tables are in [the run's record](../runs/06562e3bf/director-checks/).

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
| `orb` | Orb's full state (`tools/orb-state.mjs`), as it is. Pile-On is on there, so a check must name its mode (`"horde": false`), as all of these now do |
| `duel` | Orb's full state with Pile-On off: what a check that doesn't name its mode would play once it does |

- 3 runs at once, below-normal priority, each with a new data folder and a time limit of 300 seconds. The engine starts only through `tools/godot-run.sh`.
- A run that was stopped carries on where it was. `--again` runs everything again.
- `--only=outside_check` runs one. `--plan=keep` runs one group. `--list` prints what would run and starts nothing.
- `--overlay=<folder>` lays a park's files over each copy first, by repo path.
- `--notes=<json>` fills in the last column (stale or a fault), faults first.
- `--self-test` checks the runner with a stand-in for the engine.

**In CI** it can be one step, on a checkout that's already imported: `node docs/director/tools/run-checks.mjs --tree=. --work="$RUNNER_TEMP/director" --plan=keep,beam,2v2`. That runs 31 checks side by side. CI does it on main's data and in Orb's full state.

## Which ones are still needed

The times are 14 November's, on a busy PC. On 12 December they were about twice that.

| Plan | Checks | Time | What I'd do |
| :--- | ---: | ---: | :--- |
| `keep` | 25 | 456 s | In CI. Each tests something that is on in the game now. `planner_reads_check` holds the launch planner's cost down, counted in reads, not time (2026-12-12). `brink_fair_check` holds a person's chance on the brink to the computer's (2026-12-13). `swing_legal_check` is 77 s of it. `ring_check`, the swinging ring, plays whole fights on both arms of the landmark swing (off on main, on in Orb's builds), and takes about 90 s now |
| `beam` | 4 | 30 s | `beam_ai_check`, `beam_front_check`, `beam_move_check`, `push_mode_check`. They test the beam main plays. Orb's build plays the beam trial instead, and `beam_trial_check` (in CI) tests that. The first three switch the trial off themselves, and the fourth passes with it on, so all four hold in both. Retire them the day the trial becomes the normal beam |
| `2v2` | 2 | 15 s | `outside_check`, `ending_team_check`. No build offers two against two yet, but the sim's side of it is in CI already |
| `off` | 5 | 61 s | `walk_check`, `city_push_check`, `knock_wall_check`, `launch_cuts_check`, `relief_check`. Each tests a feature whose switch is off on main and in Orb's full state. **Not in CI.** Run one before its switch is turned on, and delete it with the feature if that is cut. `relief_check` holds Legal's RL-219 conditions, so it stays while the feature does |

Two more were answered "gate only" in November, and neither goes in CI: `launch_cost_check` stays for when the launch memos change, and `loader_check` is below.

### Retired, or to retire

- **`follow_check`, retired on 12 December.** All its rows ran with the tap chase switched off, and it is on in every build. With it on, a press after a send is the chase, which `chase_tap_check` (in CI) tests. The one thing that left uncovered, a far press after a **knock-back**, is now a row there.
- **`loader_check`** (30 to 40 minutes). It compares the `parity` set of combat templates with a frozen copy of itself. It was written to prove that moving the templates from code to data changed nothing, in September. The game plays the `dynamic` set. The EP is asking Combat. Retiring it also retires the frozen copy in `sim/director/test/combat-parity/` and the rule that Combat must refresh it.
