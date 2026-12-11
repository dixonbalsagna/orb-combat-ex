# The reel and the fall of a Pile-On enemy (Animation, 2026-12-11)

Pile-On's weak enemies take three lights to fell (fodder worth 3). The condition this answers (the stand-in, as Orb's voice): every light that does not fell shows a reel, so three lights read one, two, three, not a sponge.

## What was wrong

- A light landing on an enemy that was already reeling drew nothing: the reel was started by the change into the reeling phase, so only the first light of a string showed.
- The first reel was small: `react.stagger` moved the head a few units of a 68-unit body, which at Pile-On's framing is about a pixel.
- The fell was a stagger for 3 ticks and then flat: at game size the enemy was simply lying down.

## What it does

| Beat | Body |
|---|---|
| First light | Thrown back: head back, chest arched, both open hands flung up, front foot off the ground (`hz.hold.reel_back`) |
| Second light | Doubled over: hips driven back, head down, hands to the middle (`hz.hold.reel_fold`). On a bruiser the two keep alternating |
| Third light (fells) | Knocked off its feet (legs kicked up), over backwards, back strikes the ground with the legs still up, then flat: 20 ticks, no hang (`hz.fell`, then `down.ko`) |

- Every blow that moves the sim's reel end (`f.hd.t`) begins a reel. It is up on the blow's own tick and eases out over the last 4 ticks of the sim's hold and reel time.
- A struck enemy turns to its seat on the blow, with no turn to play, so "thrown back" is away from the blow even if it was flying past.
- Under Reduce motion the reel is at 0.85 (the seat's flinch stays at 0.6).
- The same fall serves the fallen picture a dropped body leaves (`RenderAnim.lying_pose(t)`, drawn by Rendering) and a sent or launched body.
- Data: `data/anim/horde.json` `reel` (`pose`, `again`, `weight`, `calm`) and `fallen` (`stagger` now names a sequence; its phases are keys at their starts, and `pose` is reached at `in_ticks`). Wave `horde1`.
- Render only: no sim state is read back, and with the horde off nothing changes.

## Checks (`anim_check`, "pack reel")

- Two lights reel and the third fells, at 8 and 18 ticks apart, with and without Reduce motion.
- The first reel throws the head behind the pelvis and the hands high; the second is further forward, lower, hands low; each is up within a tick.
- The gameplay hash and the fall's tick are the same with the horde poses off.
- The fall starts on its feet, kicks the feet over the pelvis, moves the hips no more than 8 units a tick and ends exactly in the knock-out pose at 20 ticks.

## Not covered

- A body sent 1 bh by a medium leaves the fight after 6 ticks, and Rendering's fallen picture then draws it at rest: the fall is cut from its 6th tick to flat.
- A blast reels an enemy the same way; there is no separate shot reaction.
