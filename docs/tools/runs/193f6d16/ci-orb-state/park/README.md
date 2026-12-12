# ci-orb-state: CI tests Pile-On in Orb's full state (Tools, 2026-12-12, on main 193f6d161)

Until now each switch was tried alone in CI and never all together. This park puts a CI checkout in the state of Orb's Pile-On build and runs the Pile-On checks there, on every push.

`ci-orb-state.patch` (sha1 43a24dc317668831486892c56da4952e56875388, no CR bytes) adds `tools/orb-state.mjs`, two jobs and one self-test step to `.github/workflows/ci.yml`, and two rows to `tools/ci-budgets.json`.

## 1. One script: `tools/orb-state.mjs`

```
node tools/orb-state.mjs <tree>           set the state in <tree>'s data, then read every key back (exit 1 if one is wrong)
node tools/orb-state.mjs <tree> --check   read only: exit 1 unless every key holds its value
node tools/orb-state.mjs --self-test      its own checks on a scratch copy (11 checks)
```

- **The state is read from the build's own lists:** every row of `tools/trial-switches.json` (all of them, with their `more` keys) and `LAN_ROWS` from `tools/desktop-local-build.mjs` (the three `--lan` adds), through those two modules' own functions (`loadList`, `choose`, `applyRows`, `lanFeature`). A new trial row is in it with nobody remembering. On this tree: 23 rows, 26 keys.
- **It edits data files**, so it refuses this repo's own folder unless a CI run says so (`GITHUB_ACTIONS` or `CI`): a stray `node tools/orb-state.mjs .` on Orb's PC edits nothing (exit 2; the self-test checks it).
- **The duplicates:** this replaces Encounter's `set-trial-state.mjs` and Simulation's `flip_trial.mjs` and `flip_lan.mjs`. They exist only inside run records (`docs/director/runs/eb0eca55/horde-check-on/park/`, `docs/sim/runs/eb0eca552/rows-own-switch/scripts/`), which I don't own and left alone; nothing else points at them. Delete them if you want them gone.

## 2. The jobs (new, in `ci.yml` after `godot-vfx-hash`; both added to `deploy`'s needs)

Each starts: checkout, Godot setup, **`node tools/orb-state.mjs .`** (set and read back), **`node tools/orb-state.mjs . --check`** (a second read), import.

| Job | Steps | Expected |
| :--- | :--- | :--- |
| `orb-state` | `horde_check.gd -- --trial` (no `--verdict`, as on main: its last line isn't one; its exit code fails the job) | 13 to 21 min (Encounter's 745 s with three runs at once; 1.3 times main's 10 to 16 on CI) |
| `orb-state-b` | `fall_flight_check` (about 7 min) and its `--negative-control` (about 2), `horde_build_check` and its control, `horde_body_check` | about 11 min |

**It fails if the state isn't fully on, three ways:** the set step reads every key back, the second step reads them again, and `horde_check --trial` fails unless every key of the trial list and Pile-On itself are on in the data. The job can't pass on main's data by mistake.

**The marked place** for the five checks whose owners are fixing their rows is a comment block at the end of `orb-state-b`: `roof_send` and `pack_land` (World), `pile_calm` (Camera), `horde_sound` (Audio) and `anim_check` (Animation), each with its script path. When a row passes, add its step there and its time to the job's budget note. Both jobs' budget is 30 of a 45-minute limit.

The self-test is a step of the existing `data` job (with `trial-switches-selftest`), so it runs on every push too.

## Checked (scratch copy of 193f6d161)

- `orb-state --self-test`: 11 checks pass (the lists read; the state covers every row and every `--lan` row; a tree not in the state fails `--check`; set, read back and set again pass; one key turned back off is found, alone; the repo's own folder is refused outside CI).
- On a throwaway export of the tree: the state set (26 keys, 0 wrong), `--check` passes, the repo's folder is refused with no CI variable.
- **One short Godot run in that state** (one process, below-normal priority, a fresh data folder): import exit 0; `horde_body_check` **HORDE BODY: 0 check(s) failed**; `horde_build_check` **HORDE BUILD: 0 check(s) failed**. That proves the state step, the import and a check run together. I did **not** run `horde_check --trial` or `fall_flight` (12 and 7 minutes each; Encounter's and Simulation's own runs cover them in this state: 284 of 284 and 0 failed).
- `check-workflows`: ok, 19 files. `ci-budgets-check`: ok. `check-scripts-table --check`: 54 unreviewed, ratchet 54. Validate: 0 errors.

## Risks

- The first CI run measures both jobs; if `orb-state` passes 30 minutes, split it with `-- --only=t...` (Encounter's section list), a one-line change per half.
- `orb-state-b` runs `fall_flight` a second time (it is also in `godot-parity-c` on main's data): that is the point, a second state, and about 9 minutes of runner time.
