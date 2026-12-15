# determinism-host-input: the render determinism check in Orb's full state

Simulation & Engine, 2026-12-14. The EP's brief: `render/tools/determinism.gd` fails in Orb's full state on unchanged main. Is it a real desync, or the check?

**It's the check. The scene doesn't change the sim in Orb's copy.** The check plays a match twice: the sim alone, and the game's scene. They weren't set up alike. The fix is one line, in Rendering's file.

| Patch | File | Owner | sha1 |
|---|---|---|---|
| [determinism-host-input.patch](determinism-host-input.patch) | `render/tools/determinism.gd` | **Rendering** (a grant) | ddfb5a13eedf9b242d91facaec77e3319b2f4232 |

Cut on `a0503ab47`. It touches the check only, so the golden can't move. Apply with `git -c core.autocrlf=false apply`.

## Why it failed

- **The scene's host adds its input setup to every match:** both players on the new input (`"v2": [true, true]`) and their assists (`SimInputHub.setup`, in `SimHost.new_match`). The sim alone was started without them.
- **In a one-on-one that changes nothing:** the computer sets the input flag again every tick (`DirAI.aiInput`), so the two runs meet again before anything is compared. Main's data passed for that reason.
- **Orb's full state plays a Pile-On** (the LAN rows turn the horde on). There a seat the Pile-On holds away or down reads no input, so its flag stays as it was set up. The flag is hashed, so the two runs part at tick 1, and the check's first comparison at tick 60 shows it.

## What I ran

In Orb's full state unless it says otherwise. One to three processes, below normal.

| Run | Result |
|---|---|
| The check as it is, seed 12345, 300 ticks | Fails at tick 60 at every rate, with the EP's hashes (840bf0c5df4b6f1f vs 173df5ffad542447) |
| A probe of the two starts | The first number that differs is the input flag, at tick 1. Every fighter stands in the same place |
| The probe, the sim alone given the host's setup | The same as the scene on every tick for 200 ticks |
| The check as it is, with the Pile-On row back off | Passes |
| **The check with the fix: both seeds, 5,400 ticks** | **Passes:** 90 checkpoints each, every rate (602 s) |
| The check with the fix, on main's data | Passes (576 s) |
| The fix's negative control (a fighter nudged by the scene) | Fails, as it must: first at tick 180 to 480 by rate |

## For the owners

- **Rendering:** the patch. The `--intro` runs already start the sim alone from the host's own setup, so this brings the plain runs in line with them.
- **Tools:** CI runs this check on main's data only. If it joins the Orb's-state runs, it needs the fix first.
- **Netcode:** nothing. Two PCs are both given the host's setup; it's part of the match key.

The runs: [docs/sim/runs/a0503ab47/determinism-orb](../../runs/a0503ab47/determinism-orb/gates.txt).
