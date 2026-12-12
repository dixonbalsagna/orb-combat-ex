# Can the ring tilt in Pile-On with Orb's switches? (2026-12-11, main e3e708949)

Short answer (by design, not a fault): **in Orb's build the steady-flight tilt scene gives 0 swings; the same scene with the trial row `landmark_swing` off gives a swing on about 20% of frames.** The line that stops the tilt is the landmark row.

## Scene

`chase_pad.gd` mode `tilt` (`--mode=tilt`): the stick never moves and the dash never lets go (one steady flat-out flight, turning round every 3,000 ticks). It is the case the nudge reads (`data/director/swing.json` `nudge`: a human flat out, stick unchanged for `steadySec`, rival beyond `rivalBeyond`). One player (the game's own Pile-On setup) and two players (`--lan`). 60 s each, headless, release export, isolated data folder. These are swing shares, not timings.

| build | one player | two players |
|---|---|---|
| A: Orb's build as played (all trial rows on, `landmark_swing` on) | 0 swings in 3 runs of 25 to 60 s | 0 swings, 0.0% of frames |
| D: the same commit with only `landmark_swing` off | 8 swings, 21.0% of frames | 8 swings, 19.0% of frames |

## The line

`sim/director/swing.gd`, `_nudgeTick`: `if not bool(c.get("enabled", false)) or lmOn(): return   # (brief 3: no swing under the floor, so no nudge)`. With `landmark_swing` on, `lmOn()` is true, so the nudge never runs, and no swing under `landmark.minDeg` (20 degrees) runs at all. In A every gate the nudge needs was true when sampled (DirSwing.on, flat out at full flat speed, rival 4,400 to 12,800 units off, 1 to 3 places within 6 degrees, no rest rule); `lm true` was the only difference from D.

Also: pack bodies never ask the flee swing nor are the nudge's flier (27e16eb70 and the horde-nudge change).

## What this does not show

- That no swing at all can start in Orb's build: a launch with no target swinging toward a landmark 20 to about 25.5 degrees off the line, a chase, or a form pause can still ask one. A 180 s brawl run (28 bodies felled by heavies) gave 0 swings, so horde sends probably do not reach the launch swing, but that is not proved.
- Encounter's ring counts (`docs/director/runs/fdbc83d9/horde-tougher-2/ring.txt`) were taken with the landmark row off, so they do not describe Orb's build.
- Headless runs, CPU side only.

## What the evidence supports (Pile-On, e3e708949, these switches)

- The plain chase is clean on the CPU (fly scenes: one player p99 11.2 ms, 0.01% of frames over 16.7 ms).
- The brawl drops are mostly the ground profile re-read (`pile-on-feel/README.md`); it is the same with roof_send and pack_landing off. The roof smash adds a smaller step on top (about 1.3 ms of ground fill in a roof window).
- The ring's tilt is not a factor in Pile-On with these switches: `landmark_swing` (on in Orb's builds) removes swings under 20 degrees and with them the nudge, and 27e16eb70 took the flee swing from pack bodies on purpose.
- The graphics card and the old PC are unmeasured. What Orb saw on the old PC is **not reproduced here**, and nothing here explains it.
