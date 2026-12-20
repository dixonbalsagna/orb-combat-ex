# lerp: the engine's blend in GDScript, for the Mac (Simulation, 2026-12-20)

EP's brief of 20 December, after Simulation's Mac read. Orb's friend plays on Apple silicon against Orb's Windows PC. The engine's `lerpf` is `from + (to - from) * weight` compiled in C++. A compiler for a machine with fused multiply-add may round it once where x64 rounds twice, so the two machines can part by a bit. Seven calls in hashed sim code use it.

Cut on 2a1741938. Gates: `docs/sim/runs/2a1741938/lerp/gates.txt`.

## The patches

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `lerp.patch` | 368001b3 | `sim/core/mathx.gd`: `SimMathx.jlerp(from, to, weight)`, the same maths in GDScript, each operation rounded on its own; `sim/core/tools/lerp_check.gd`, new | Simulation's |
| `grant-tools-lint.patch` | 03dc29db | `tools/lint-determinism.mjs`: a rule, `engine-fma`; `tools/lint-determinism-selftest.mjs`: its cases (137 checks pass); `.github/workflows/ci.yml`: the lerp check and its negative control, after the two-states check | **Tools' (a grant)** |
| `grant-world-blast.patch` | 012fc92d | `sim/world/blast.gd` lines 83, 122, 128: `lerpf(` becomes `SimMathx.jlerp(`, nothing else | **World's (a grant; World said yes)** |
| `grant-encounter-brawl.patch` | 66e6bdb9 | `sim/director/brawl.gd` lines 352, 1983, 3836, 4627: the same | **Encounter's (a grant; Encounter said yes).** Line 1983 sits in the context of Encounter's frozen walls-sends hunk (DirBrawl._pop): whichever lands second gets a one-hunk re-cut, Encounter's if walls-sends is second |

All four apply with `git apply` on HEAD; they don't depend on each other's order, but land them together, so the rule lands with the switches. 0 CR bytes.

## The rule

`engine-fma` flags the engine's blends and curves in `sim/core`, `sim/director`, `sim/world` and `sim/input`:
- bare: `lerp`, `lerpf`, `smoothstep`, `remap`, `wrapf`, `ease`, `cubic_interpolate`, `cubic_interpolate_in_time`, `bezier_interpolate`, `bezier_derivative`;
- as a method: `.lerp`, `.cubic_interpolate`, `.cubic_interpolate_in_time`, `.bezier_interpolate`, `.bezier_derivative`.

`SimMathx.jlerp` is ours. `inverse_lerp` and `move_toward` round alike everywhere, so they pass. Without the two allow entries the rule finds exactly the 7 calls below and nothing else in the sim.

## The 7 calls, switched here as grants

The EP's call, with World's and Encounter's yes: each owner's calls switch in this park, so the rule lands with no allow entries. On x64 the switch changes no hash: lerp_check shows jlerp gives lerpf's bits for 201,568 inputs and the edges, and the hash trace is the same line for line on HEAD and on the park.

| Owner | File | Lines | What |
| :--- | :--- | :--- | :--- |
| World | `sim/world/blast.gd` | 83, 122, 128 | the blast's crater energy, damage and radius, by charge |
| Encounter | `sim/director/brawl.gd` | 352, 1983, 3836, 4627 | the heavy's hold, a height by charge, the heavy's reach, a charge's worth |

## Gates

All on the park with the three grants applied (`docs/sim/runs/2a1741938/lerp/gates.txt`):
- lerp_check: 201,568 inputs, 0 differ (Windows x86_64). Its negative control, a fused lerp, differs on 36,008.
- The hash trace (the trace park's script, 5 matches, 3,600 ticks, every 60): 300 lines each, 0 differ between HEAD and the park, in main's data and in Orb's state.
- parity: 90 ok, 0 FAIL, golden passed. Determinism passed. replay_xproc passed. load_split: the director is a load of its own.
- The lint passes the whole sim with no allow entry for it. Without the switches it finds exactly the 7 calls. Its self-test: 137 checks.
- The data job: 41 steps, 0 failed.
