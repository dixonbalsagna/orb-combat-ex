# juggle_check's "data's off" row in Orb's state (Simulation, 2026-12-21; urgent, for main's CI)

**The failure.** `sim/core/tools/juggle_check.gd` has a row, "juggle off by the setup is the data's off". It compares a match whose setup turns the juggle off with a match whose setup says nothing, so the data's own switch decides. On main the data has the juggle off, so the two are the same match.

Since Tools turned the six Pile-On rows on in Orb's state (ff7ef3276), that state's data has the juggle on (`horde.json` `juggle.enabled`). The second match then plays with the juggle on and has four more flight slots (13 bodies, not 9), so the row fails. CI runs this check in Orb's state ("Juggle core, in Orb's state", job orb-state-c), so main's run goes red there.

**The fix (`juggle-check-orb.patch`, one file of mine).** Where the data has the juggle on, the second match runs with the data's switch set off, and the setup's slot count reads that too (`SimHorde.jugOn_`). Both go back as they were right after that run, the way `horde_check` and `net/tools/trial.gd` already set them. So the row compares against the data's off in any state. In main's data nothing changes: the switch is already off, so nothing is set. The row's line says when the switch was set off.

**Gates** (`docs/sim/runs/2771a4c7e/juggle-check-orb/gates.txt`). The trees were main at 2771a4c7e and the same in Orb's state (`tools/orb-state.mjs`, 54 keys), each with and without the patch. Every run went through `tools/godot-run.sh`, headless, at below-normal priority.

| Run | Main's data | Orb's state |
| :--- | :--- | :--- |
| Before the patch | PASS | **FAIL: the one row**, "juggle off by the setup is the data's off" |
| After the patch | PASS, with output identical line for line to before | PASS (0 failed) |
| `--negative-control`, after | PASS (the hang's row fails, as it must) | PASS (the same) |

These are the commands CI runs: "Juggle core" in godot-sim, and "Juggle core, in Orb's state" in orb-state-c. I didn't run `ci-local`: the change is one Godot check file and touches no data or node step.

**To land:** `git apply docs/sim/pending/juggle-check-orb/juggle-check-orb.patch` on main (it applies on 2771a4c7e). Nothing else moves: no hash, no data, no other check.
