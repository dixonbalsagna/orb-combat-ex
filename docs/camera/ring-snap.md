# A tap of Up: how a fast ring turn should look (Camera, 2026-12-21)

On paper; nothing has been run. The rules are Game Design's (rulings-2026-12-19 §9.7) and the turn is Simulation's.

**The answer: fix the speed, not the time.** Turn at 98° a second at most. A right angle then takes 1.2 s and a small turn is much quicker.

| Turn | 15° | 30° | 45° | 60° | 90° |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Takes | 0.40 s | 0.57 s | 0.73 s | 0.88 s | 1.19 s |

A flat second would turn 90° at 123° a second. 98 is the most our travel limit allows for a turn this long (`docs/world/ring-any-angle/camera.md`). Today's flash limit is 60, so **even 98 needs a flash reading first**. At 60, 90° takes 1.8 s.

**What makes it a snap**
- The world moves within two ticks of the press, and is at full speed in 8 (0.13 s).
- It lands softly over 24 (0.4 s), with no overshoot and no bounce.

**What keeps it from being a cut:** every step is drawn, and the far land slides past the whole way. A real cut is only for players who chose one (Reduced motion, or World turning on Cut).

**What keeps it from being a lurch**
- **You don't move.** You're the pivot: same place on screen, same size, same tilt. Today any swing of 18 ticks or more adds a low angle and a lean, so a ring turn must skip both.
- **One move at a time.** No zoom, strip or landscape shot until 0.35 s after it lands.
- **If your partner moves, the turn bends** toward them. It never restarts. If a beam stops it, it brakes over 10 ticks.
- **Feet.** Enemies ride the ring, so the ground slides under anyone standing: 630 units for a body 400 away in a 90° turn. They need to be off the ground, or it will look like skating. That's for Simulation and Animation.

**In the split:** only your half turns. The divider stays put, and the split can't open or merge until the turn has landed.

**On one full screen:** over a network it's the same turn, filling the screen. In local play one picture means one ring, so nothing turns.

**A gap in the rules.** Both players start locked, and §9.7 says a tap then does nothing to the ring, so Up would usually look broken. I'd have every tap also ease your view toward your partner's side over 0.5 s, and hold it about 1.5 s. It's also the nearest thing to Orb's "aligned with their co-op partner".

**To judge it:** clips of 30° and 90°, each at 60, 98 and 123° a second, in the split and on one screen.
