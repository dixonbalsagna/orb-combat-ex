# friend-read-town-pattern (Tools, 2026-12-21)

The RL-471 stretch, done by flying the whole pattern TOWARD THE TOWN. Two files: `tools/first-run/key-pattern.json` (D to A, RIGHT to LEFT: the fly-on, the two charge holds and the three beam holds go left) and the selftest check that names the pattern's keys (45 checks still).

## Why
The match starts at the same place on every seed (probed with 777, 4242, 12345; x about 72,800). To the RIGHT there is nothing for 11,000 ticks: the old pattern's first building damage came at tick 11,172. To the LEFT the first houses are a few hundred units off and the town is 3,000 to 8,000 units away. With the pattern mirrored, the headless probe (Orb's state, 16,000 to 19,500 ticks, seeds 777, 4242, 12345) reads:

| moment | old pattern (right) | mirrored (left) |
| --- | --- | --- |
| building damaged in stages / felled (RL-471's building moment, beam and body) | first at tick 11,172, 21 felled | first at tick 626 / 699; 242 to 365 stages, 38 to 56 felled |
| craters | 1 or 2 | 11 to 13 from tick 656 |
| juggle sends / slams / beams fired | yes / yes / 35 | 177 to 217 / 11 to 12 / 27 to 42 |
| charge to full (level 3 release) | after tick 11,000 | first at 13,267 (12345) or 16,259 (777); needs the long span |
| bruiser | yes | yes (first 7,388 to 7,467) |
| speedster | no | 1 in seed 12345; none in seeds 777, 4242 (wave 3 is not always reached) |
| a body INTO a building (`building_hit`) | 0 | **0** |

## The finding (RL-471: only a miss after the stretch is one)
Ten key variants (long low flights, heavies in all four directions, heavies while flying either way, the mirrored pattern) and 8 seeds-and-variants, about 100 launch plans: **`building_hit` was never fired.** What the probe shows in Orb's state:
- Going left into the town makes the director plan BUILDING SMASH (it was the chosen launch 2 to 3 times a run, with a building as the target; `launch_depth` fires with it).
- Eight ticks later the body is **air-braked** (`air_brake` text "ready" at +8 ticks) and the Pile-On juggle takes it: it never flies to the building. The walls and the meet (ADR 0015 parts 2 and 3) are off in this state (`meet.json`, the walls row is parked and not in Orb's list).
So a body into a building cannot be made with ordinary keys in the friend's copy as it stands; it is a game fact, not a pattern gap. Buildings are still damaged in stages and felled by beams, blows and slams from tick 700. For Encounter or Combat if Orb wants the planned smash to fly: the plan is made, then the body is braked.

## Checked
Selftest 45 ok; content screen 0 failing; patch applies on f6c649382; the timeline of the new file is byte-identical to the one probed. No Godot after this on this PC (the probe window), no dispatch.

## Next
The 3,000-frame run (50926996206) was dispatched on f6c649382 with the OLD pattern, to prove the driver fix; it says nothing about this pattern. After this lands, one more short run (3,000 frames) shows the town damage and F9 in the new pattern, then the 20,000.
