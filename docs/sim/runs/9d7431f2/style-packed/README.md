# The style tracker's counters packed, and the fighter's "owned" rule (Simulation, 2026-12-21)

Cut 1 of `docs/sim/snapshot-cost.md`, with the rule Netcode's cut 2 reads. The EP approved it to land on main after a37b0e39f's chain.

## The change (`style-packed.patch`: sim/core/state.gd and sim/core/mood.gd)

- **The style tracker's six counter arrays become `PackedInt64Array`** (`StyleState`: `cur`, `buckets`, `win`, `total`, `enterT`, `leftAt`). `SimMood._zeros` and `newStyle` make packed arrays, and every read and write stays as it was.
  - The values are whole numbers, and SimHash reads each one as `float(x)`, so no hash can move.
  - A rollback snapshot then copies each array in one block instead of walking 714 numbers a body. In the note's quiet-window timing (13 bodies), a body's copy fell from 53 to 44 µs and a save from 996 to 865 µs on average.
  - Only `sim/core/mood.gd` and `sim/core/hash.gd` read these arrays (`sim/core/tools/batch.gd` reads only the label).
- **`Fighter.SNAPSHOT = {"owned": {...}}`** names the 13 sub-objects each fighter holds alone, by class: `act`, `input`, `style`, `kik`, `hd`, `jug`, `wel`, `brk`, `fle`, `form`, `flt`, `ai` and `lastSeen`.
  - Today `net/snapshot.gd` reads only "share", "skip", "shallow" and "shared", so this changes nothing until Netcode's generator reads it (cut 2, in Netcode's plan of 3e843acc5).
  - The comment says a field that ever shares its object must leave the list. Netcode's alias guard is the check that keeps it true.

## Gates (`docs/sim/runs/16bf1e139/style-packed/gates.txt`)

The trees were main at 16bf1e139 (after a37b0e39f's chain) and the same in Orb's state (57 keys), each with and without the patch. Every run went through `tools/godot-run.sh`, headless, at below-normal priority.

| Gate | Result |
| :--- | :--- |
| `hash_trace` (duel, lan, vs2, pile, trial), before and after | 301 of 301 gameplay lines the same, in main's data and in Orb's state |
| The snapshot probe's end hash, before and after | the same in both states. A body's copy: 48 → 39 µs (main's data, 5 bodies); a parked one 53 → 44 µs (Orb's state, 13 bodies) |
| `parity.gd` | 90 ok, golden check passed |
| `render/tools/determinism.gd` | passed, in main's data and in Orb's state |
| `replay_xproc_check` | PASS in both states; the negative control catches 4 of 4 breaks |
| `load_split` | ok; the negative control catches 3 of 3 |
| `rollback_check` (CI's default with its negative control, fights2, trial, and pileon in Orb's state) | PASS, 0 failures across 8,520 confirmed-tick comparisons; the negative control catches 4 of 4 |
| The whole godot-sim job: its 14 steps, and all 58 `sim/input/test/*_test.gd` | every one exits 0 with no FAIL (power_check's negative control shows the breaks it must) |
| `node tools/ci-local.mjs --jobs data,sim` on a clone of main 54126188b with the patch | 47 of 47 |

**To land:** `git apply docs/sim/pending/style-packed/style-packed.patch` on main (it applies on 54126188b). No hash moves, so the golden stays as it is.
