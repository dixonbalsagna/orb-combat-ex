# ci-rebalance: no job over its budget, and the deploy unblocked (2026-12-12)

Cut on `3db1460eb`, from the times of run 49033167537 (`97bd42254`). CI files and Tools' table only; no game file or data.

| Patch | sha1 | When |
| :--- | :--- | :--- |
| `ci-rebalance.patch` | `c9cca97350bc13c6ea3866c495def92f55c50382` | now |
| `ci-anim-parts.patch` | `799d7665ad9fb554adf5e4fcbb9e163e2746fa34` | later: after the first one, and after Animation's `anim-parts` is proven and landed |

```
git apply docs/tools/pending/ci-rebalance/ci-rebalance.patch
```

## anim_check

Animation's split (`docs/animation/pending/anim-parts`) is parked but **not yet run**, so for now the whole check runs once a night in Orb's state, in the new `.github/workflows/orb-nightly.yml`. **It gates no deploy.** It has never finished on a runner, so its length and its result are both unknown.

The second patch puts it back on every push as `orb-state-anim`, three parts, with Animation's `--parts-selftest` first, and removes the nightly. It assumes `--part=i/n` as parked.

## Jobs, in minutes (run 49033167537 → expected)

| Job | Was | Expected | What moved |
| :--- | ---: | ---: | :--- |
| `orb-state-c` | 45+ (cancelled) | 22 | anim_check out |
| `godot-parity` | 30.8 | 22 | director checks out |
| `godot-parity-b` | 22.1 | 20 | two states out; ballistic shots and Simulation's six steps in |
| `godot-parity-c` | 13.5 | 20 | grab and charges in |
| `godot-sim` | 24.7 | 17 | cross and field static out |
| `godot-sim-b` | 26.3 | 12 | the horde pair out |
| `godot-roll-render-b` | 28.1 | 28 | nothing (see below) |
| `godot-roll-render-c` | 34.7 | 22 | ballistic shots and grab and charges out |
| `godot-audio-vfx` (budget 20) | 22.8 | 16 | all eight UI steps and the overflow check out |
| **new** `godot-horde` | | 16 | the horde pair |
| **new** `godot-states` | | 21 | two states, cross, field static |
| **new** `godot-director` | | 18 | director checks, Animation's three steps, the UI steps |

- Animation's bake and socket checks are in `godot-director`, not `godot-roll-render-b`, which has no room.
- UI's "five" and the overflow check moved with the other two UI steps (restart and text size), so UI's checks are in one place.
- The deploy waits for the three new jobs. `roll-render-c`'s budget is now 30 (was 40); its limit stays 60.

## Also in the first patch

The scripts table matches a gate script by its path, not its file name alone; the ratchet goes to 5 (Rendering's five).

## Checks

Node only, in a scratch copy: workflow lint and its self-test, workflow shell and paths, ci-budgets, the scripts table and its self-test (28), launch ratchet, validator, content screen and record-paths pass. A line-by-line audit of `ci.yml`: the one run line gone is anim_check's (now nightly); the new ones are Simulation's six and Animation's three, and the new jobs' set-up. **Nothing has run on a runner**: every "expected" figure is a sum of measured steps.
