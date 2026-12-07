# Settings survive a restart (UI & UX, 2026-11-28; X-20)

`ui/tools/restart_check.gd` runs the real game twice on one data folder:

1. **save:** changes 20 settings on the Settings screen (effects quality and beam detail among them), rebinds Light on the Remap screen, picks the computer's level and intros on the start menu, starts a match, and closes the game with the pause menu's Quit;
2. **check:** a new process. Reads them all back, and checks that the effects level, controller layout, volume and text size are in force, not only remembered.

```
ORB_RUN_DATA=<an empty folder> bash tools/godot-run.sh --path . --script res://ui/tools/restart_check.gd -- --phase=save
ORB_RUN_DATA=<the same folder> bash tools/godot-run.sh --path . --script res://ui/tools/restart_check.gd -- --phase=check
```

It refuses to run on a folder that is not a run's own.

## In CI

Each run ends on a verdict line (`RESTART SAVE: 0 failed`, `RESTART CHECK: 0 failed`) for `tools/gate.mjs --verdict`, and waits for the game by the clock. The step (after a project import; `GODOT` is the engine):

```yaml
      - name: 'Settings survive a real restart (the game run twice on one data folder; UI)'
        timeout-minutes: 10
        run: |
          export ORB_RUN_DATA="$RUNNER_TEMP/orb-run-data/restart"
          node tools/gate.mjs --verdict -- bash tools/godot-run.sh --path . --script res://ui/tools/restart_check.gd -- --phase=save
          node tools/gate.mjs --verdict -- bash tools/godot-run.sh --path . --script res://ui/tools/restart_check.gd -- --phase=check
```

When it is wired, its reason in `tools/check-scripts.json` is deleted (the ratchet's check asks for that); `unreviewedMax` stays.

## The built program (2026-12-01; X-20's second half)

A program ignores `--script`, and the presets leave `ui/tools/` out, so the checks live in `ui/tools/restart_check_core.gd` (a Node) and the script above only adds it. For a built program, Tools' `tools/restart/restart-program-check.mjs` takes a scratch copy of the commit, adds the core and a one-line probe (never in the game), exports the host's desktop preset as a release, and starts the **program** twice on one data folder of its own:

```
node tools/restart/restart-program-check.mjs --out restart-windows.md     (on Windows; on Linux it exports the Linux preset)
```

The program's own start (its start scene, then main) is what is tested, not a second copy of it. The desktop-builds workflow runs it on both runners. What it does not cover: closing by the window's own close button (the run closes by the pause menu's Quit), and a package as downloaded (it is the same preset, exported again with the check added).

## Found by it, and fixed

- **Start put back what Settings had changed.** The start menu kept its own saved copy of "Move guide", "Screen shake" and "Captions" and applied it at every Start. The boxes now show what Settings holds, and Start leaves a player's "Always" for control hints alone.
- **Effects quality did nothing** (Rendering's `render/core/main.gd`; a grant): nothing read the saved option.

## Not covered

A package as downloaded (the program check exports the same preset again, with the check added).
