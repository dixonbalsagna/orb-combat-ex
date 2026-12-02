# Park: trial-seed-pick, the trial's desync rows pick their own seed (Netcode, 2026-12-01)

**One patch:** `trial-seed-pick.patch` (`237dff01fa1b`): `net/tools/desync_check.gd` and `docs/net/trial-setup.md`. It applies on main 02fc5163. No protocol change.

## What it does

`desync_check --setup=trial --seeds=auto` picks its seed before anything else runs and prints it. It takes the first seed from 1 whose straight run, at the row's length and checkpoint spacing:
- has a tick for every trial injection (`_nearCheck`, as the row uses it);
- has one of each event the trial needs (`NetTrial.missing`): a stream, a grab and a ballistic shot;
- keeps each injection's change to its checkpoint (`_heals`). A straight run with the change made, as the session's perturb makes it, must still differ from the plain run's `SimHash` at the first checkpoint after it. This catches what a tick alone can't: seed 2 with a checkpoint every 30 has a tick for flee's wind, but the change heals by 90.

**Its line** names the seed, the time it took, and each seed it passed over with why:

```
seed pick: seed 3, at 720 ticks and a checkpoint every 60, in 18.7 s (passed over 1: no streams, grabs; 2: nothing for stream to change)
```

**Deterministic for each commit:** the sim and the bots are seeded, and the order is fixed. A change to the fight's flow can move the pick, and the line shows it.

**If no seed works:** it tries seeds 1 to 24 (`SEED_PICK_MAX`). If none works, the row fails with every seed's reason.

**Other setups:** `--seeds=auto` without `--setup=trial` fails with a line saying so. Explicit `--seeds=...` works as before.

## Results

On main 02fc5163 plus the patch. The record is `docs/net/runs/02fc5163/trial-seed-pick/`. There are no SCRIPT ERROR lines.

| Row | Result |
|---|---|
| `desync_check --setup=trial --seeds=auto --ticks=720 --profiles=lan,p120` | picks seed 3; **PASS**: 10 runs, 0 failures; coverage 65 of 65; all four injections caught (660, 660, 420, 180) |
| the same with `--negative-control` | picks seed 3 in 18.7 s; **PASS**: 4 of 4 caught |
| the control on lan only, as CI will run it: `... --profiles=lan --negative-control` | picks seed 3 in 20.0 s; **PASS**: 2 of 2 caught (stream-blind and space-blind); 192 s locally, against 362 s for both profiles |
| `... --seeds=auto --every=30` | passes over seed 2 because flee heals; picks seed 3; **PASS**: 10 runs, 0 failures |

## CI change

In net-7's two trial desync lines (and the gate's list), `--seeds=3` becomes `--seeds=auto`, and the negative control runs on lan only (`--profiles=lan`, the EP's pick for margin). Nothing else changes:

```yaml
      - name: Desync check, the trial setup (the trial's injections are caught at a checkpoint; the check picks its seed)
        run: 'node tools/gate.mjs -- "$GODOT" --headless --path . --script res://net/tools/desync_check.gd -- --setup=trial --seeds=auto --ticks=720 --profiles=lan,p120'
      - name: Desync check, the trial setup, negative control (the trial's own blind digests, on lan; the check picks its seed)
        run: 'node tools/gate.mjs -- "$GODOT" --headless --path . --script res://net/tools/desync_check.gd -- --setup=trial --seeds=auto --ticks=720 --profiles=lan --negative-control'
```

**Cost:** the pick took 18.7 to 20.0 s locally (three straight runs and four short ones), so about 25 s a row on CI. The control on lan alone drops its p120 half, the dearer one (lan runs have no rollbacks), which saves about 3 to 4 minutes. net-7 should land at about 25 minutes, against a 30-minute budget.

**Why lan is enough for the control:** a blind digest's miss doesn't depend on rollback re-runs. The full digest's catch under p120 is still proven by the main row, which keeps both profiles.

**The rollback rows** stay on seed 2. They need only the events, not a checkpoint crossing.
