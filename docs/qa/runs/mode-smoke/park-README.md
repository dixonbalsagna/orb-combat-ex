# The mode smoke (the candidate-day script) (QA, 2026-12-01; EP brief, next-jobs QA job 2; exit lines X-05 and X-02)

**State: parked, not applied.** Nothing here is in `qa/` or `.github/` yet. **Re-cut for RL-341 and run green on a Windows program built from 1eac53dc (and, before the guard, 6262c80b); not run on Linux (no runner dispatched), so the acceptance line "runs on the Linux runner" is not met yet.**

## What it is

One command per platform that unpacks the built desktop program, adds one autoload from outside, and has the program do what X-05 asks of each mode that its own list calls ready: start it from the menu with a pad, play it to a result, rematch, leave. It then presses A on each Coming row (nothing may happen) and ends with Quit, Close the game, and a clean exit by itself. It writes a text record.

```
node qa/smoke/modes.mjs --package <zip | tar.gz | unpacked folder> [--speed 6] [--modes solo,versus] [--record]
```

- **Windows (on a PC):** `node tools/desktop-local-build.mjs --platform windows`, then the command above with the zip it names.
- **Linux (on the runner):** dispatch `.github/workflows/mode-smoke.yml` (a twin of `linux-soak.yml`: same build, same lock and route scan, same refusal of a commit not on main, text only out).
- **Record:** `--record` writes `docs/qa/runs/<commit8>/modes-<windows|linux>/` (`summary.md`, `summary.json`, `stdout.log`) the only place the record goes (Legal RL-341; no line in Legal's candidate folder; it meets no gate). The Linux workflow's artifact holds `summary.md` and `summary.json`, to be saved there. Every record is cleaned of paths and then scanned for this account's and PC's names before it is written; a record that holds one is not written and the run fails.

## Files (copy `files/` over the repository root)

| In `files/` | Lands at | Owner |
| :--- | :--- | :--- |
| `qa/smoke/modes.mjs` | `qa/smoke/modes.mjs` | QA |
| `qa/smoke/modes_probe.gd` | `qa/smoke/modes_probe.gd` | QA (scratch only: never in an export; the workflow fails the build if its name is in the program) |
| `qa/smoke/modes_guard_selftest.gd` | `qa/smoke/modes_guard_selftest.gd` | QA (the guard's negative self-test; the workflow runs it before the export) |
| `.github/workflows/mode-smoke.yml` | same | Tools (the file is theirs; QA wrote it) |

## What was run (2026-12-01)

- **After the RL-341 re-cut (the guard):** a Windows program built from **1eac53dc**: every check line PASS, 153 s of wall clock (`solo` KO at 295 s of play, `versus` at 182 s). Record: `docs/qa/runs/1eac53dc/modes-windows/`. The guard's self-test passed (exit 0); with the guard's call removed from a scratch copy of the probe it failed 3 rows (exit 1).
- **Windows program, built from 6262c80b** with `tools/desktop-local-build.mjs --platform windows` (an owner-private package, built in scratch and deleted afterwards): every check line PASS, 171 s of wall clock. `solo` KO at 186 s of play, `versus` KO at 213 s, each rematched and left; the six Coming rows did nothing; Close the game ended it with exit 0. Record: `docs/qa/runs/6262c80b/modes-windows/`.
- **A failing case:** the same package with `--play-wall 3` (a match cannot finish): exit 1, the `solo` row FAIL at `play`, every later row FAIL. So a mode that hangs or never ends fails the run.
- **On the project tree** (eed10810), while the probe was written: the same flow passed.
- Three things the probe had to do for a headless run, each a fact about the game worth knowing: a headless window is 64 by 64 and `--resolution` does not change it, so the probe sizes the window to 1920 by 1080 or the list of modes is never drawn; the pause list and the match-over list are laid out in columns, so the probe asks `UiPause.moved` for the route; the first screen is never raised headless, so the list is reached from the pause list.

## What it checks, a line each (the record's table)

For every ready mode (today `solo` and `versus`, read from the game's own list, so a mode that lands joins by itself): the list opened with the pad; A on the mode opened the setup; Easy and no intros set and Start lit; the match began with the right number of people; it was played to a result (a KO or a no contest) with the layout's keys; the match-over list opened; Play again began a new match; the rematch ran 10 s; Main menu brought the list back. Then: A on each Coming row left the list as it was; Quit asked; Close the game ended the program by itself with exit 0; the run marker is gone; no SCRIPT ERROR; no ERROR line (the engine's exit-time leak lines excluded).

## Limits, said plainly

- **Headless only** (the rule of the project and Legal's RL-279, condition 1). A headless run never raises the first screen, so the list is reached through the pause list's Main menu. The first screen's own raising, the Rail's fit on a real screen, any picture and any sound are not read here.
- **Pad events, not a pad:** a headless run has no controller. The probe sends the game the pad events a controller would (D-pad, A, Start). Wiring of a real pad is what G23 and the testers' sheet are for.
- **The clock is faster** (`--speed 6`, the most the host takes: 6 ticks a frame). The sim is the same fixed step; `--speed 1` is real time and takes ten minutes or more a mode.
- **One person plays a match** with a scripted attacker (the layout's keys), against Easy in `solo`, and against a body standing still in `versus` (Player 2 is not played).

## The guard (Legal RL-341, answered 2026-12-01)

RL-341 allowed this on its own row (RL-279 did not speak of a press), keeps RL-279's four conditions and adds one: **the probe refuses to run, before any press, unless the engine's display server is headless** (it asks `DisplayServer.get_name()`, not the launcher's arguments). It refuses in `_ready` before it sizes a window or touches a setting, and `_tap` and the key presses check again. `qa/smoke/modes_guard_selftest.gd` is the negative case: a probe told its display is called Windows, X11 or wayland refuses and sends no press (a windowed Godot is never started for a test; `display_override` can only make the probe refuse). Without the guard those rows fail.

## Apply and check

1. Copy `files/` over the repository root.
2. `node tools/check-workflows.mjs`, `node tools/check-workflow-shell.mjs` and `node tools/lint-godot-launch.mjs` pass on the result (run on a scratch copy with it applied: 2026-12-01, all three pass; `check-workflow-paths` skips outside a git checkout).
3. `godot --headless --path . -s res://qa/smoke/modes_guard_selftest.gd` exits 0.
4. After applying, dispatch the workflow on a commit of main and save its two text files as `docs/qa/runs/<commit8>/modes-linux/`.
5. `node tools/content-screen.mjs` and `node qa/run-all.js` pass.
