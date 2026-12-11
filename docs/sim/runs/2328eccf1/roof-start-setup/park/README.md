# roof-start-setup: a Pile-On starts by World's town in match setup

Simulation, 2026-12-11. The EP's ask, for Encounter's roof-send-horde. Cut on main 2328eccf1; it applies on 625fe3b6e. It applies before or after `fall-flight` and Encounter's roof parks: the files differ, or the hunks are apart.

**Why.**
- Encounter moved the seats to World's start spot (`WorldBrunt.roofStart`) on the run's first live tick. That's a jump of up to about 4,600 units.
- The reason was that match setup has no director hook. The move belongs in setup, and the core can make it there itself: the core may name World classes, only no director class.

**What it does** (`roof-start-setup.patch`, sha1 f64ac77b16d95fa64f5a1e69e9b8ca98af222250):
- **`SimHorde.start(S)` in `sim/core/horde.gd`:** with World's `data/biomes/roof.json` on, a horde match's seats in the fight move to World's spot, read from the first seat. Each keeps its height over the ground and starts still; the away seat stays parked.
  - It's Encounter's own move, done before the first tick, so the first tick, the camera and any intro start there.
  - The first seat lands on the spot itself, so Encounter's first-tick `roofStart` read from it finds the same spot: a move of 0.
  - No draw from `S.rng` and no new state.
- **The call:** `SimCore._mEnd` in `sim/core/sim.gd`, once the structures are bound.
- **Off** (the switch, or not a horde match): it returns at once, so nothing moves and the golden is unchanged. The golden's matches are not hordes, so the call returns before reading anything.
- **The check:** a row in `sim/core/tools/horde_build_check.gd`. Roof on, seat 0 begins on the spot read from the roof-off start (planet 7, touch 2: x 76350 to 74930, 10 houses in reach), at its height, still. The away seat stays parked, and the first tick moves the seat 0.0. Roof off, it begins where it did.

**For Encounter:** keep the first-tick `_roofStart` for the lean's seat integers and the feed line. Its move is now 0 (drop it, or leave it). On the combined tree, with this park, fall-flight and roof-send-horde applied, the row's "first tick moves it" reads Encounter's code too: see the records.

**Checked** (records: `docs/sim/runs/2328eccf1/roof-start-setup/`): horde_build_check 0 failed, 0 SCRIPT ERROR, on this patch alone and on the combined tree. 0 CRLF.
