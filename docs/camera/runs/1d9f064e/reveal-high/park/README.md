# reveal-high: no fast-flight reveal starts high up (Camera, 2026-12-15)

**Flying fast more than 20 body heights above the ground, no reveal starts: the picture no longer opens out and tilts onto sky.** A reveal already under way as he climbs past plays out exactly as it always has. One patch on top of `calm-panes` v3b (sha1 `30c25cab`), `pitch-ease` (`2af1a520`) and `orb-dials` (`69da5e37`), on main at `04cfa6272`. The look gate hasn't been taken. `docs/camera/high-flight.md` says why. Orb's high flight is read in `docs/camera/runs/f53caca62/high-flight/`.

`CamParams.REVEAL_HIGH` (20 body heights) is the ceiling; `REVEAL_HIGH_ON` turns it off.

## Second version: only the start is stopped

Rendering's staged fast climb failed the flash read with the first version (3.5 at 1024x768 against 2.5 without it). That version closed a reveal under way as he passed 20 body heights, so the picture came back in on him mid-climb and the city's towers swept past bigger. Now the ceiling only stops a reveal starting; one under way keeps going while he flies fast, at any height, and ends as it always has.

## What it was doing in Orb's match

Orb's build, seed and small planet, a player flying up to 155 body heights for 4 minutes:
- **16 reveals,** open 1,690 ticks while travelling and 241 with a fight on. All 241 were 20 body heights up or more.
- **High up each one halved the fighter,** from 12% of the height to 6%, and tilted the picture 6°. Climbing fast it made 23 to 36 violent starts a minute.
- **With this patch: none.** The same match on the whole stack counts 0 reveals. Every one of the 16 started above 20 body heights.

## The rows (`pile_calm_check --reveal`)

One player flown fast at 5,000 units a second over the ground, the match held:

| | This one | The old way (`--reveal-old`) |
| :--- | :--- | :--- |
| At 8 body heights | the reveal opens and tilts 6°, as always | the same |
| At 60 body heights | no reveal, level, the fighter 12% of the height in Orb's state (10% on main's data) | opens, tilts 6°, the fighter 5.1%: **fails** |
| Climbing from 8 to 60 | the reveal under way as he passes 20 plays out tick for tick as with the ceiling off | the same |

## The checks (2026-12-15)

This patch applies on top of calm-panes' third version (v3b, sha1 `30c25cab`) and the layers below it, on main at `04cfa6272`. The whole stack (calm-panes v3b, Rendering's `main.gd` line, pitch-ease, orb-dials, reveal-high, curve-one) was proved by applying it in order to an archive of main and comparing every file with the files under test.

At the top of the stack, on main at `2a3163453`, both data states:

| | Main's data | Orb's state |
| :--- | :--- | :--- |
| `pile_calm_check`, whole | 64 of 64 | 64 of 64 |
| `--angle` (pitch-ease) | passes | passes |
| `--reveal` (reveal-high) | 3 of 3; `--reveal-old` fails, as it should | the same |
| `--one` (curve-one) | passes; `--one-old` fails, as it should | the same |
| `target_frame_check` | 36 of 36 | 36 of 36 |
| `split_vision_check` | 1,303 of 1,303 | 1,303 of 1,303 |
| `horde_view_read --calm`, 12 runs | not run | 72 of 72 |
| One player, every tick, with orb-dials at 0 against pitch-ease's first park | identical | identical |
