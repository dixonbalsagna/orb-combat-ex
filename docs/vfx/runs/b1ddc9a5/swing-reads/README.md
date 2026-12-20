# Effects cost on turning frames: ground reads (2026-12-20)

Performance's turn read (`docs/sim/runs/47a568934/swing-index/turn-read.txt`) puts `vfx.consume` +1.0 to 1.25 ms over a still frame on turning frames with one tick.

## Cause

On a swinging tick the line turns, so every ground column is sampled from the world again (`SimField` keeps a column for one frame only). The effects layer redoes no meshes and re-lays nothing; it reads the ground, and each fresh read is dear.

Profile: headless debug build, the city brawl with asked swings, microseconds a consume, swinging against still.

| Section | Extra while swinging | Fresh column reads a tick (swinging / still) |
|---|---|---|
| `debris.step`: the ground test under debris | 950 to 1,700 | 14 to 23 / 0.3 |
| `rocks.step`, then `react.step`: the ground at each fighter | 260 to 300 | 2 / 0 |
| Everything else | under 20 (no reads) | 0 |

The ranges are across runs of the same scene, which do not repeat tick for tick.

## The patch (picture unchanged)

`apply.patch`: `rocks.gd` and `react.gd` ask for the ground only when their answer can matter (the fighter is at the tier where rocks or rubble can lift, and not busy), plus one row in `effects_check.gd`.

**It saves little: about 0.1 ms in the debug build.** It takes 260 to 300 microseconds out of the effects section, but 57% of those two columns are read again later by the rest of the game, which then pays instead.

I did not run Performance's turn read: a 0.1 ms change is below that tool's spread from run to run.

## What is left, and it is most of it

The debris ground test. Only 14% of the columns it reads are used by anyone else, so the cost is real. Most of the reads are under building chunks lying on the ground or just above it. No piece can skip the read without risking a different picture: under those pieces the ground moves 2 to 32 units a tick during a swing (a fighter is 75 tall).

Choices, none built:

| Choice | Picture | Saving (debris part) |
|---|---|---|
| A. Simulation or World make a fresh column read cheaper on a turning line (about 70 microseconds each in the debug build) | unchanged | every reader gains, size unknown |
| B. Resting pieces test the ground every other swinging tick, alternating by column | a resting piece can be one tick of ground movement off during a swing | about half (estimate) |
| C. Resting pieces stay on their place on the planet through a swing, as the meteor trail does | changed: rubble turns with the ground instead of sliding over it (my reading of the code, not looked at) | most reads of resting pieces, less the cost of moving each piece (not measured) |

B and C change what the player sees, so they would need the side-by-side.

## Checks

`effects_check` passes, with the new row. `hash_check` passes. `git apply --check` passes on the working tree. No grant needed.
