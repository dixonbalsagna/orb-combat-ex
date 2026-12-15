# A charge let go and closing in, and charging in the air (Animation, 2026-12-14)

**Passes the whole `anim_check`; stills taken (not committed, they show the fighters).** Goes on top of [`charge-handin`](../charge-handin/), after [`charge-carried`](../charge-carried/). Render only.

    git -c core.autocrlf=false -c core.eol=lf apply docs/animation/pending/charge-flight/charge-flight.patch

Files: `render/anim/anim_fighter.gd`, `render/anim/tools/anim_check.gd`, `docs/animation/charge-plant.md`. No grant. Applies after the other three on main `5df4d468e` (tried in order).

## What you press and what you see

| | Before | Now |
| :--- | :--- | :--- |
| **B held, let go from range** (he flies at the rival) | The charged arm and crouch are dropped at once, and he flies with the ordinary flight pose | He flies with the loaded arm, legs trailing; the pose is gone within 2 ticks of arriving, and the blow takes over |
| **A charge held off the ground** (B or the stick, in the air) | The charge pose's legs run on the air | Arms and torso are the charge's; the legs hang as the hover has them |
| **The tremble at full** | On the hips | After the legs, so the hips in the air don't carry it away |

All of it needs `grabCharge`: nothing changes on main. It is a look change in Orb's copy (B's closing flight and charging in the air).

## Checks

- `_test_charge_held`: let go at 66 from 5.5 body heights, the loaded hand moves 14 units or less over the flight and the charge is gone within 3 ticks of the sim's clock after arriving (the blow's hit-stop holds that clock for about 7 ticks, so it takes that much longer on the frame count). Held 220 units up, the feet are within 6 units of the flight's and the hands 8 or more from it.
- `_test_charge_plant`: B let go at 60 may be drawn until tick 90 (stick still 74); the flight takes about 16 ticks.
- **The whole `anim_check`**, main's data, with the grant and the three parks, on main `5df4d468e`: **122 sections, 12,204 checks, 0 failed** (2,782 s, one Godot process, other sessions' runs going). Short set (plant, held, hand-in, cut, B hold, stick class) in main data and Orb's state: 0 failed. Not run: the whole check in Orb's state (yours to run on HEAD).
- **Found while rebasing:** the sim's "thrown" end arrives on the arrival tick, with the state `locked` and the rush still on, so the first version (which waited for the end) kept the charge 8 ticks after the flight; it now cuts when the rush ends.

## Stills (scratch, not in the repo)

Before = main plus grant, carried, hand-in; after = plus this. In `scratchpad/br/`: `s_close.jpg` (let go from range), `s_air.jpg` (held in the air), `s_airclose.jpg` (let go in the air). The flight is quick (about 13 ticks) so the ground difference is small: the legs trail instead of running. The air is clearest: before, he runs on the air; now the legs hang.

## Not checked

Play by a person; the look beside the reference build in motion (the stills are every tick, scenes of 66 to 100 ticks); a stagger or dodge on the closing flight.
