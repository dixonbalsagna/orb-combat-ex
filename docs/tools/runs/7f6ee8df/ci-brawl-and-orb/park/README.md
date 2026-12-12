# ci-brawl-and-orb (Tools, 2026-12-12): Rendering's two new checks, and nine more checks in Orb's state

One patch, `ci-brawl-and-orb.patch` (sha1 b3010c5fb1b2, 79 lines, 0 CRLF), for `.github/workflows/ci.yml` and `tools/ci-budgets.json`. Cut on main `7f6ee8df1` with Rendering's two patches (`docs/rendering/pending/brawl-budget/`) applied. It lands in the same commit as those two: the checks must exist in the tree for CI to run them. No Godot was run for this.

## 1. Rendering's two checks, in `godot-roll-render-b`

| Check | Where | Time |
| :--- | :--- | :--- |
| `render/tools/rebake_reach_check.gd` | after "Foreground line" | about 100 s |
| `render/tools/shadow_share_check.gd` | after it | about 65 s |

Both end on a verdict line, so both go through `gate.mjs --verdict`. Main's data. **Why that job:** the last three runs of `godot-roll-render-b` took 17, 18 and 18 minutes; `godot-roll-render` took 30, 22 and 21, and `-c` 27 to 35. With 165 s added it expects about 21 of its 30. Without the two steps the scripts table reads 56 against 54.

Not in CI: their `--negative-control` runs. Rendering's README says each fails as it should; add them if you want the control gated (about 2 more minutes in the same job).

## 2. Orb's state: nine checks in `orb-state-b`

Added after the three that were there, each by `gate.mjs` (with `--verdict` where the check prints a verdict line):

| Check | Owner | Verdict line | Time |
| :--- | :--- | :--- | :--- |
| `sim/world/tools/roof_send_check.gd` | World | yes | 177 to 212 s (World's notes) |
| `sim/world/tools/pack_land_check.gd` | World | yes | about 1 min (not recorded; a guess) |
| `audio/tools/host_check.gd` | Audio | no (exit code) | 58 s on main (Audio's notes) |
| `audio/tools/beam_sound_check.gd` | Audio | no | 18 s on main |
| `audio/tools/brawl_check.gd` | Audio | no | 9 s on main |
| `audio/tools/carry_check.gd` | Audio | no | 10 s on main |
| `audio/tools/moments_check.gd` | Audio | no | 29 s on main |
| `audio/tools/tug_check.gd` | Audio | no | 9 s on main |
| `audio/tools/snap_check.gd` | Audio | yes | 80 s on main |

The audio times are `godot-audio-vfx`'s step times on run 48998591715 (and Audio's notes for the host check, which CI doesn't run). Audio's records in `docs/audio/runs/d29f797f/` have **no times**, only exit codes, so these are main's numbers; in Orb's state the arms play more, so I took 1.5 times.

**Does it need an `orb-state-c`? No.** `orb-state-b` ran 11 and 11 and 14 minutes. Nine checks add about 10 (roof send 3.5, pack landing 1, the seven audio checks 213 s times 1.5, about 5.5): about 25 of its budget of 30, with a limit of 45. The next run measures it. If it runs over 30, `orb-state-c` takes the seven audio checks (one new job, three more lines: the job, its `deploy` need, a budget row).

Both jobs' budget notes and `ci-budgets.json` rows say the same.

## 3. Still not in, marked in the job

The marked place in `orb-state-b` now lists only what is waiting:

- `pile_calm` (Camera, in a few hours)
- `anim_check` (Animation)
- `horde_sound` (Audio, waits on Orb's listen: 7 rows)
- `coop` (Audio, waits on Simulation's cross-shot: 2 script errors in Orb's state until then)

## Checks run (scratch copy of main with both Rendering patches applied)

- `node tools/check-workflows.mjs`: ok, 19 files (the step names with a colon are in double quotes).
- `node tools/ci-budgets-check.mjs`: ok.
- `node tools/check-scripts-table.mjs --check`: 56 against a ratchet of 54 before the patch, **54 after** (281 in CI).
- `node tools/validate.js`: 354 files, 0 errors. `node tools/trial-switches.mjs --check`: 20 rows ok.
- The patch applies to the tree with `git apply --check`; touches no other file.

## Not proven

- Nothing here ran in CI. Whether the nine checks pass together on the runner in Orb's state is the first run's to say; the EP says they pass in Orb's state on the PC.
- The audio and pack landing times are estimates (above). The first run replaces them.
- `host_check` was not in CI before; it joins here only (in Orb's state), so main's data does not get it.
- `coop_check` is not added: it still prints 2 script errors in Orb's state.
