# Orb's playtest item 15: "fighters defeated by energy blasts stay stuck in midair" (19 December)

Encounter, for the EP's brief. Orb's copy a6e1b168, screenshot 15-22: three pack bodies lying flat (Animation's fallen pose, `down.ko`) high over the trees, two players in a Pile-On.

## Answer: the fallen pictures keep their old ground when the course turns

- **The sim isn't it.** Every felled pack body reaches the ground or goes away. Each probe below is Orb's state on today's main (9e75f17e9), 3 seeds of 9,000 ticks (2.5 minutes):
  - One seat shooting.
  - Two human seats.
  - Bolts, blasts tapped and fully charged, Y's mediums and B's heavies.
  - Near the ground and up high (about 2,000 units over it).

  That's 180 to 400 falls a run, about 16,000 launched body-ticks with B. No felled body stays in the air 5 s, and no pack body is ever left in a state that doesn't end. A beam never fells a pack body: it lowers its hit points, which Pile-On doesn't read.
- **What Orb saw is the fallen picture.** When a pack body goes away (felled by a bolt, or landed after a send), the sim parks it out of sight. The pane draws a picture of it lying where it fell (`render/core/pane_world.gd`, `_take_falls` and `_draw_fallen`, Game Design's "a knocked-out body lies where it fell"). The picture keeps two things from that moment:
  - its place on the line (x, z);
  - the ground's height there (`_fallen_at[j][2]`).

  It drops to that height and stays.
- **When the course turns** (the rest swing, the tips, the landmark swing: all on in Orb's state), the line runs over other ground. The picture is still drawn at its old x on the new line, at the old ground's height, so it hangs in the air or sinks under the ground.
- **Measured** in the game scene itself (`render/main.tscn` headless at 1280 by 720, Orb's state, seat 0 fighting, every picture followed; a scratch probe):

| Seed | Pictures taken | Course turns | Near the player (2,500 units): the largest gap to the ground under it now | Pictures over 100 units off | Over 300 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 7 | 92 | 7 | 1,682 units | 66 | 52 |
| 11 | 94 | 5 | 2,359 units | 52 | 41 |

  A picture lies on its ground until the first turn, then drifts off: about 40 units after a tip, hundreds after a rest swing. That's the high lying bodies in 15-22. Below the ground they're hidden, so only the high ones get noticed.
- **"Energy blasts"** is how Orb felled them (RB with X or Y, and charged shots). Any fall leaves a picture, and the turns move them all alike.

## The fix: Rendering's file

`render/core/pane_world.gd` is Rendering's. Two ways, Rendering's choice:
- **(a) The quick one: ground it every frame.** In `_draw_fallen`, read the ground under the picture now, `maxf(WorldTerrain.groundY(S, x, z), WorldWater.surfaceAt(S, x))`, in place of `_fallen_at[j][2]`. That's at most 64 reads a frame. It always lies on the ground, but it stays at its line x, so during a turn it slides with the line over the land, as the roads did before streets-laid (Orb's items 1 to 3).
- **(b) The right one: keep its place on the planet.** Store the planet point where it fell, and each frame map it to the line as it is now, using the laid-line read Rendering built for the streets (`WorldLanes.laid`). Ground it there, and hide it if it falls outside the band the pane draws. It then lies where it fell, as Game Design's page says, through any turn.

Either way it's a change Orb sees, so it goes through the look gate (ADR 0010). A row for Rendering's check: fell a body, turn the course 90°, and its picture lies on the ground under it, within a few units, with (b) at the same planet point.

## The sim-side row

Not needed for this bug, since the sim already lands every body. If the EP wants it as a guard, a horde_check row could fell bodies in the air by each attack (bolt, tapped and charged blast, Y, B) with fall flight on and off, and check each lands or goes away within 300 ticks. The probes above are its draft.
