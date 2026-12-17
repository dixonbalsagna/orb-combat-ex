# horde-default-sim (Simulation, check only)

The EP's brief of 2026-12-17: the 15 Simulation checks on Tools' horde-default list name `"horde"`, and `fall_flight_check`'s "trial" scenario turns on the Pile-On trial switches too. Each check was then run on main's data and in Orb's full state (`tools/orb-state.mjs`: 29 keys of 26 rows). Made on 668ff5dac. It applies on 6cf290d20, and none of its files changed in between.

## What changes

`horde-default-sim.patch`, 17 files: 16 checks in `sim/core/tools` and `tools/horde-default.json` (Tools' grant). No game code; the golden can't move.

1. **Pile-On named.** All 15 checks were written for one on one. Every match they start now says `"horde": false`: the setup literals, the helpers that build one (`setup3`, `FIELD`, `fd`, `_new`, the input hub's setups), and the five matches started through `SimReplay.recorder` (ballistic row 8, beam_segments' replays, flee D, frame's replay, well's replays). On main's data this changes nothing, because the data's own switch is off. `size_host_check`'s main-scene part plays the game's own New match, so it follows the data's default, and a comment says so; its host matches name `horde`, which `SimHost.planet_key` never reads.
2. **`fall_flight_check` "trial":** `NetTrial.apply(true, true)` and `apply(false, true)`, so the scenario is Orb's trial switches with the Pile-On ones. That includes the kept target, so the check's own `targetWas` handling goes.
3. **The lint's baseline.** `node tools/lint-horde-default.mjs --write` takes the 15 out of `known`, 65 to 50. The lint and its self-test (16 of 16) pass.
4. **Rows that broke in Orb's state for reasons other than Pile-On** (found by running every check there; probes in the record):
   - Three rows asserted main's value of a switch Orb's state turns on: the well (`well.json`), the beam stream (`beamseg.json`) and the flee rules (`vitals.json`). Each now prints the data's switch instead. Tools' trial-switch checks already hold main's `from` values. The rows about "a match that says nothing follows the switch" hold the data's switch off, as on main, and put it back. `well_check` gains a row: with the data's switch on, a match that says nothing is the same as one that names it on.
   - **`frame_check` both ways:** the well draws the two standing fighters together and moves the swing's pivot (245 against 250 ticks). The row names `"well": false`, since it is about the swing on the same ground; then it's 258 every way.
   - **`flee_check` SL:** in Orb's state, seed 47's eight pursuits are all caught; seeds 48 to 54 each have slips. The scene now runs from seed 47 until one has a slip, at most 8 seeds, and the rule holds in every match played.
   - **`beam_segments_check` replay:** in Orb's state, seed 71's computer never fires a beam in its minute; 72 to 75, 77 and 78 do. The row now plays from 71 until one has a stream beam, at most 8 seeds.

## Checked

Every check in the patch was run plain in both states: 16 of 16 pass. CI's negative controls (box_turn, field_static and its ceiling, fork, frame, launch_tier, power, rec, fall_flight) were run in Orb's state, where the change takes effect, and each passed as it must. On main's data both sweeps stop at their first seed, as before. Record: `docs/sim/runs/668ff5dac/horde-default-sim/`.

## Notes for the EP

- **The lint doesn't count `SimReplay.recorder(` as starting a match.** Three of the misses fixed here were recorder matches (ballistic, beam_segments, well), and the lint would have passed without them. Other scripts start matches that way too: `parity.gd`, `cross_check.gd`, `horde_gates.gd`. That's Tools' call.
- `tools/horde-default.json`'s `known` is a list other parks also edit with `--write`. If one lands first, re-run `--write` on the result rather than applying this hunk by hand.

    git -c core.autocrlf=false apply docs/sim/pending/horde-default-sim/horde-default-sim.patch
