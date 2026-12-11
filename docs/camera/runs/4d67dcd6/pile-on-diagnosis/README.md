# Pile-On camera: what makes it thrash (Camera, 2026-12-10)

Step 1 of the pile-on-calm brief: records only, no change to the game. Built on main 4d67dcd63.

## In one paragraph

In a single-player Pile-On, the one view frames your fighter plus every pack body that is in the fight within 8 body heights of you. The pack churns: a body rushes in from 3,000 units away, comes into reach, its weight ramps up in 10 ticks, it is beaten within about 20 ticks, and its weight drops to 0 in one tick when it goes away. Then the next one arrives. Each join and each drop moves the set's edges, so the zoom target and the centre pull change several times a second. Who is framed changes about 260 times a minute. The camera then:
- reverses its sideways drift 241 times a minute, nearly all of them within half a second of the last;
- reverses its zoom 147 times a minute;
- moves faster than a quarter of the screen width a second 58% of the time.

Your fighter stays steady on the screen: it leaves the middle 70% of the picture less than 1% of the time. The whole world swings round them, and that is what Orb saw. Pile-On moves the camera about four times as much as a 1v1 between two AIs.

The second cause is smaller: the one view follows your own fighter tightly. With no pack framed at all, the sideways drift still reverses 114 times a minute, because the gate pad turns and dashes all the time. A still zone answers that one.

## What it is not

Each of these was switched off one at a time; the numbers are the average of six runs:

| Switched off | Sideways reversals a min | Zoom reversals a min | Moving faster than 0.25 w/s |
| :--- | ---: | ---: | ---: |
| nothing (as built, main) | 241 | 147 | 58% |
| the pack's weight in the framing set (scratch switch) | 114 | 14.5 | 39% |
| the pack's centre pull only (scratch switch) | 138 | 143 | 48% |
| the swing view | 242 | 147 | 58% |
| the close brawl | 241 | 147 | 58% |
| the launch shots (peak, director, follow-through, reveal) | 294 | 145 | 60% |
| the readable framing | 300 | 150 | 60% |
| (a 1v1, both seats AI, for scale) | 63 | 27 | 17% |

- **The target frame and the kept target:** both were off in Orb's build fdc0ed4d (its build record), so they are not the cause.
- **Splits:** with one player there are none (0 mode changes, 0 cuts).
- **Launch shots:** none started in a single-player Pile-On (0 a minute), and switching them off makes it worse.
- **The swing and the close brawl:** they change nothing here.
- **Hit pushes:** the many hits are what churn the pack, but they don't move the camera themselves.

The source is the horde's framing set (`SplitRig._many_set`): the pack in reach counts as the partner, joins at `MANY_REACH_RATE`, drops to 0 at once when it goes away (`_F_out`), and the set's bounding centre pulls the focus by up to `MANY_PULL`. It runs every tick against a pack that changes every few ticks.

## Orb's build

Orb's build is fdc0ed4d with its 13 trial switches, Pile-On and the planet dials (scratch tree pco, set from the build record). It reads the same as main (five runs): 231 sideways reversals a minute, 123 zoom reversals a minute, who is framed changing 219 times a minute, the zoom reversing 11.5 times per 10 s (up to 21), and no wind-up at you beginning outside the picture (0 of 38). Not framing the pack does the same there as on main. See results.txt. Side find for Simulation: with `well` and `flee` on in a Pile-On, `sim/core/well.gd:154` and `sim/core/flee.gd:243` read a missing value on every tick at fdc0ed4d (`'ext'` and `'winded'` on Nil). It is printed, not fatal. Main has both switches off.

## The stand-in's pass lines, as measured (main, six runs of 60 s, seat 0 on the gate pad, Reduce flashing on)

| # | Line | Pass | Main today | The pack not framed |
| :-- | :--- | :--- | :--- | :--- |
| 1 | Changes of who is framed you didn't cause | 6 a minute, never two in 2 s | **260 a minute, 257 of them within 2 s of the last** | 0 |
| 3 | Your fighter moving more than 0.25 of the width in a second (outside launches) | never | 0.8% of the time, at most 0.36 | 0.1%, at most 0.30 |
| 4 | Your fighter in the middle 70% by 75% | 98% of the time, never off screen | 99.7%, never off screen | 99.1%, off screen 2.5 ticks a run |
| 5 | Sideways drift reversing when you didn't turn round | at most 4 in any 10 s | **2.4 per 10 s on average, up to 6.8 in one 10 s**, plus 68 a minute right after you turned | 1.4, up to 4.7 |
| 6 | Zoom: changing more than a fifth in a second / reversing | never / at most 2 in 10 s | 5.1% of seconds, up to 42%; **13.6 reversals per 10 s, up to 27** | 0%, up to 15%; 2.6 per 10 s, up to 6.5 |
| 9 | Cuts | none | none | none |
| 10 | A wind-up at you that begins outside your picture | none | none of 37 | 0.5 of 37 |

- **Lines 3 and 5 are new readings.**
  - Line 3 is the place of your fighter's chest on the screen against a second earlier, every tick, outside a second after a launch.
  - Line 5 is the sign of the picture's sideways speed smoothed over a quarter of a second, counted when it is over 0.03 of the width a second. Reversals within half a second of your fighter turning round are counted apart. The gate pad turns often, so most reversals follow a turn; I'd count those too, above a speed, because a turn shouldn't swing the world either.
- **Line 7** (your target in the picture) and **line 2** (changes you caused) need the kept target on: Orb's build had it off.
- **Line 8** (the ring's tilt) needs the swing measured with a target: not measured here.
- **Line 11** (the horizon): the rig never rolls the picture (the swing turns the world about the vertical, and the divider's angle is the only angle it has), so it passes by construction.

## How it was measured

`pile_probe.gd` (in this folder as probe-pile_probe.gd.txt), built on `render/camera/tests/horde_view_read.gd`:
- Simulation's gate setup, the gate pad on seat 0, and seat 1 away (one player alone);
- a SplitRig set as the game sets it, with Reduce flashing on (every build players get), stepped after each tick with that tick's events;
- runs 0 to 5 (seeds 1000 to 1005, easy, medium and hard), 3,600 ticks each.

Two scratch-only switches were added to the scratch copies of `split_rig.gd` for the table above: `dbg_pack_off` (no pack weight) and `dbg_no_pull` (no centre pull). They are not in any patch.

Trees:
- pcm is main 4d67dcd63 with `data/fight/horde.json` enabled;
- pco is fdc0ed4dc with Orb's 13 trial switches, the horde and the planet dials (setsw.py).
