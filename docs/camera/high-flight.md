# The picture when flying high (Camera, 2026-12-14)

Orb, after the playtest of 14 December: "especially when i fly high up there seems to be some distortions in the speed lines and how the camera handles movement". The read is in `docs/camera/runs/f53caca62/high-flight/`: Orb's build, seed and small planet, a player flying up to 155 body heights.

## What the picture is like up there

- **Above about 20 body heights no ground is in the picture, only sky.** The speed lines and the camera's own moves are all that show the flight.
- A flat-out lap of the small planet takes 16 s.

## What changes

1. **reveal-high: no fast-flight reveal above 20 body heights** (`CamParams.REVEAL_HIGH`, switch `REVEAL_HIGH_ON`).
   - The reveal opens the picture out and tilts it 6° to show the ground a fast flight crosses. High up there is no ground to show, so it only halved the fighter (12% of the height to 6%) and tilted the sky.
   - Easing those tilts in and out swept the sky past while the player hardly moved. Climbing fast, it made 23 to 36 violent starts a minute.
   - Only its start is stopped: a reveal already under way as he climbs past 20 body heights plays out as it always has. Closing it there brought the picture back in on him mid-climb, and the towers below swept past bigger (Rendering's staged climb, 2026-12-15).
2. **curve-one: one player is placed where he's drawn** (`CamParams.POC_CURVE_ONE`; `docs/camera/curve.md`).
   - On the small planet a body 150 body heights up is drawn 1.9 times as far from the middle as the flat sum says. The camera's place missed the drawn player by 7% of the width at 100 to 150 body heights, 19% at worst.
   - His moves in his box showed up to twice as large as the camera reckoned, so its corrections came late. Now the one-player calm picture uses the same sum as two players.
