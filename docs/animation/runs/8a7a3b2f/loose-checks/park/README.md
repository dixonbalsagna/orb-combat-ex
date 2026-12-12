# Parked: the two animation checks that ran nowhere (2026-12-12)

The EP's brief: `bake_check.gd` and `socket_check.gd` were in no workflow and no gate. Both were run on main's data and in Orb's full state (`tools/orb-state.mjs`) on a clean export of 8a7a3b2f1, one Godot process at a time, below normal. `loose-checks.patch` changes the two check scripts and one dated line of `pose-pipeline.md`. No game code, data or pose changes.

## As found

| Check | Main's data | Orb's state | Class |
| :--- | :--- | :--- | :--- |
| `bake_check` | eager and lazy agree (1458574935, 1125 poses) | the same | Stale: it only printed a line and always exited 0, so it could not go red |
| `socket_check` | red: hand reaches the chest at 48, foot at 44 (58 needed) | red: 46 and 40 | Stale, not a game fault |

**Why `socket_check` was red.** The contact solve got a second weight on 2026-10-31 (`_ci_wb`, the body's share: the lunge and the step-in). The check sets only the limb's weight (`_ci_w`), so every blow since was measured with the body standing still. With the weight set, the hand reaches 82 and the foot 74. In Orb's state it also played a Pile-On match and moved two of its nine bodies by hand; it now names `horde: false`, and both states print the same table.

## The repair

- `socket_check`: sets both weights, clears the other leftovers of the last blow, plays a duel, and ends on `SOCKET CHECK: N failed`.
- `bake_check`: two new arguments. The eager run writes its line with `--out=`, the lazy run compares with `--against=` and ends on `BAKE CHECK: N failed` (exit 1). With neither it prints what it printed before. The hash differs between machines, so none is written down.

## Verdicts

| Check | Verdict | Time on this PC | Reason |
| :--- | :--- | :--- | :--- |
| `bake_check` | CI, main's data | 9 s + 9 s | The only check that the game's lazy bake gives the same poses as the eager bake every tool uses |
| `socket_check` | CI, main's data | 30 s | Cheap, and it was wrong for six weeks because nothing ran it |

Neither needs an Orb-state line: the numbers are the same in both states.

`socket_check`'s limit: its pass line (58) is well under today's reach (82 and 74), so it only catches a large break, such as the lunge and step-in being lost. `anim_check` already reads contact error in real matches. Its main use is the printed table for spacing strikes. If CI time is tight it is the one to move to the gate only.

## For Tools

CI lines, after an import:

```
node tools/gate.mjs -- "$GODOT" --headless --path . --script res://render/anim/tools/bake_check.gd -- --eager-bake --out="$RUNNER_TEMP/bake-eager.json"
node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://render/anim/tools/bake_check.gd -- --lazy-bake --against="$RUNNER_TEMP/bake-eager.json"
node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://render/anim/tools/socket_check.gd
```

The first `--` after `gate.mjs` is its own; the second is Godot's. `tools/check-scripts.json`: `unreviewedMax` 17 to 15, and the table written again.

## Proof

On the patched scripts, through `tools/gate.mjs`: both pass on main's data and in Orb's state. Faults put into a scratch copy, then taken out again:

- hand and foot with no lunge or step-in: `socket_check` 2 failed (48 and 44);
- one queued pose's hips moved half a unit: `bake_check` 1 failed;
- one queued pose never baked: `bake_check` 2 failed (1124 poses against 1125);
- a lazy run's file given as the eager one, or no file: `bake_check` 1 failed.

`git apply --check` passes on 8a7a3b2f1. `anim_check` was not run: nothing it reads changes.
