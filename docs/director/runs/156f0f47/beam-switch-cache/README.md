# The beam trial's switch, read through kept references (beam-switch-cache)

Encounter, 20 December. Simulation's Pile-On tick profile (`docs/sim/pileon-tick-profile.md`) found `DirBeamSpace.on()` costing about 14 µs a call. `planted()` costs it again, and every free body's step asks through `SimDir.holdMove`. Simulation left the cut to Encounter, as long as it's exact. It is: every answer is the old one, and no hash moves.

## What it does

`DirBeamSpace.on()` stood for a chain:
- the move's switch, which takes in the stick's switch (Controls' right-hand switch or its force), the front's switch, stationary and the beam plays' own switch, `DirInterrupt.on()` and `DirData.beamAtFire()`;
- the aim's switch, which walks the front's chain again;
- the trial's own switch.

Each link reread nested data, and the front's chain was walked three times.

Now `on()` reads through kept references:
- **Checked by identity on every call:**
  - the data `DirInterrupt.data()` returns, which also covers the grab charge's own copy;
  - its beam plays, front, move, aim and trial blocks;
  - Controls' timing data and its switches;
  - the templates and their forced profile.

  A dictionary replaced, such as a check's `data["space"] = {...}`, a reload or the grab-charge copy, is read again at once.
- **Read on every call:** each link's `enabled`, `stationary` and the right-hand switch, from those references, with each tool force as before. A value changed in place is seen at once, including `cfg["stationary"] = false` in four checks and `sw["rightStick"] = true` in about forty, with or without `invalidate()`.
- **Kept between calls:** only `DirInterrupt.on()` and `DirData.beamAtFire()`. They read the templates, which nothing writes after loading, and they're keyed by the templates and their profile, as `DirData.perfectBlock` is.

`DirBeamSpace.onSlow()` keeps the chain as it was, for the checks. `planted()` reads `on()`, so it gains the same.

**Speed** (one process, a busy machine, so the ratio is what counts): about 3.3 µs a call against the chain's 13, about four times faster, in main's data and with the trial's switches all on. Simulation's clean tick timing can take it from there.

## The check

`beam_move_check` gains `_switchCache`. Every change is put back afterwards.
- **Each link alone:** from everything on, each of the thirteen links is turned off and back on:
  - the forces: the stick, the front, the move, the aim, the trial, the grab charge;
  - stationary, the beam plays, the trial's block replaced, the move, the aim;
  - the right-hand switch in place, with no `invalidate()`;
  - the templates' profile (parity has no beam at its fire).

  After each one, `on()` must give `onSlow()`'s answer: 26 asks.
- **400 seeded changes** of the same thirteen, each followed by both. The chain is on 92 times and off 308.
- **A negative control,** run once in a scratch tree: `stationary` frozen at the last refresh, as a naive cache would keep it. It fails the first row (two links read wrong). The 400-change walk alone would have missed it, which is why the first row is there.

## The patch

`beam-switch-cache.patch`: `sim/director/beam_space.gd` and `sim/director/tools/beam_move_check.gd`.
- **Re-cut on a37b0e39f** (21 December: the online and controls chain, with Encounter's sig-off-face, landed). The only meeting was at the end of `beam_move_check`, where both add rows: sig-off-face's `_stickOnly` and `_lastStand` come first, then this park's `_switchCache`. All of them run.

## Gates

**The re-cut, on a37b0e39f** with the patch, against the same commit clean, in main's data and in Orb's state as CI builds it (now 57 keys of 54 rows, the six Pile-On switches on):
- the 12 AI matches: 0 of 12 differ in either state;
- `beam_move_check`: 0 failed (sig-off-face's rows and this park's);
- the data job: 47 steps, 0 failed;
- the checks that change these switches in place, each 0 failed: `beam_front_check`, `outside_check`, `beam_ai_check`, `stick_check`, `aim_throw_check`, `flee_check`, and `beam_trial_check --ci`;
- Controls' input tests, all 58: none failed in main's data. In Orb's state one fails, `horde_refusals_test` ("the stick's beam, pushed in a horde match, is refused"), and it fails the same on clean a37b0e39f: Orb's state now has Pile-On's beams on, which lift that refusal;
- World's `beam_grid_check` fails 3 rows, the same on clean a37b0e39f. Its shooter fires with RT + B, the plain B since sig-off-face landed, so it fires no beam. It isn't in CI.

**The first cut**, on 9364d5f50 with the patch, against the same commit clean:
- **The 12 AI matches:** 0 of 12 lines differ in main's data, in Orb's state as CI builds it, and with the six Pile-On switches on. 0 script errors.
- **The checks that change these switches in place**, each 0 failed:
  - `beam_front_check`, `outside_check`, `beam_ai_check`, `stick_check` and `aim_throw_check` (Encounter's);
  - `flee_check` (Simulation's) and `beam_grid_check` (World's);
  - `beam_trial_check --ci`;
  - `beam_move_check`, with the new rows.
- **Controls' input tests**, all 54 of `sim/input/test`, in main's data and in Orb's state: none failed. That includes the two that replace the trial's block in place.
- **The data job:** 47 steps, 0 failed. 0 CR bytes.
