# Showing the land from up high: seven ways, side by side (Camera, 2026-12-18)

You asked to see approaches that best show off the landscape (pick 3 of the ground-speed-view page). These are stills from the game itself: today's main, with each approach switched on in a scratch copy.

**How to read the sheets.**
- Each sheet is one place. The rows are the approaches; the columns are how high you are: standing (1 body height), 12, 30 and 50 body heights up.
- The places:
  - `view-small-town.jpg`, `view-small-coast.jpg`, `view-small-hills.jpg`: the small planet.
  - `view-medium-town.jpg` (a city on high ground: its towers fill the view at every height), `view-medium-coast.jpg`, `view-medium-hills.jpg`: the standard planet.
- Landscape only: the fighters, effects and interface are left out of the picture. The camera still frames two fighters hovering side by side, so it is placed exactly as in a fight.
- Noon sky, planet 7. A cell marked "same as ..." is the same picture: there the approaches don't differ yet.

## The approaches

| Row | What it is | In your copy? |
| :--- | :--- | :--- |
| Level | No tilt: the picture before 17 December. | Not on your keys (the tilt is on in your copy) |
| Tilt, cap 12 / 15 / 22.5 | The picture tips down just enough to keep the horizon low in the frame (0.85 of the way down), never more than the cap. 15 is where your copy starts. | Yes: Ctrl+F4 steps the cap |
| Cap 22.5, horizon at 0.80 | The same, holding a little more ground in the picture (a fifth of it instead of a seventh). | Yes: Ctrl+F5 "more ground" with Ctrl+F4 at 22.5. **No new key** |
| Cap 15, wider lens (45 degrees) | The lens widens as you climb (33 degrees at 12 body heights, 45 from 30 up). Shown the cheap way: the camera stays where it is. | **No: needs building** (about a day for Camera and Rendering) and a key |
| Look down (cap 40, horizon 0.65) | My extra. Up high the picture tips well down, so the planet fills a third of it. | **No: two new dial steps** (cap 40 and horizon 0.65) on the keys you already have. No new key |

**The fighters' size.** Every approach but the wider lens keeps the fighters at fight size. With the 45-degree lens they're drawn at about two thirds of their size. Animation measured a Pile-On striker at about 100 pixels tall in a 1280 by 720 picture; with this lens they'd be about 65. Motion detail under about 15% of a body height (about 10 pixels at that size) can't be seen. If the camera moved in to keep them full size instead, the land behind would swell and rush while the lens changes.

## What the pictures show

- **Standing,** every approach is the same picture: the tilt and the lens only come in as you climb.
- **12 body heights.** Level has already lost the ground on both planets; only tall towers and peaks still show. Every tilt keeps the near town or coast in the bottom of the picture, and the three caps look the same: the tilt there is under all of them (about 9 degrees on the small planet, 4 on the standard). The look-down shows the most land at this height.
- **30 body heights,** where the choice matters:
  - Small planet: cap 12 keeps a hilltop; cap 15 a strip of land; cap 22.5 or the horizon at 0.80 a real view (the hill, the town, the beach). The look-down and the wider lens show the most.
  - Standard planet: everything from cap 15 up keeps a broad band of land (the coast, the towns, the city's towers).
- **50 body heights.**
  - Small planet:
    - cap 22.5 keeps a band along the bottom (the hill and the town);
    - the horizon at 0.80 gives the same picture here, since both stop at the 22.5 cap;
    - the wider lens about the same;
    - the look-down the most, about a third of the picture;
    - cap 15 a sliver, cap 12 nothing.
  - Standard planet: cap 15 keeps a band of land, cap 22.5 or the horizon at 0.80 a broad one (the coast, the towns, the city's towers), and the look-down the most.
- **Mountains.** On both planets a mountain beside you fills much of the picture, at any height up to 50 (the hills sheets). The game's mountains reach 2,800 to 4,200 units, 37 to 56 body heights.
- **The sky** is most of every picture once you're up high. Rendering can make the ground read better if needed.

## My suggestion

- For the view from up high without new work: **cap 22.5 with the horizon at 0.80**. Both are steps already on your keys; try them while you fly.
- If you want land at 50 body heights on the small planet: the **look-down** steps before the wider lens. They're two dial steps against a day's building, and the fighters keep their size.
- The look-down's cost: from very high it starts to look down at a map more than out at a view.

## The view preview (prototype/view-toy): does it mislead?

It's close. Its camera numbers are the game's (the lens, the distance, the caps and steps, the tilt's speeds), and where the ground leaves the picture matches Camera's sums within about 1 body height. Where it differs:
- **Clouds.** The preview draws a cloud layer about 36 body heights up, so from 50 you look down on clouds. The game has no cloud layer down there; its clouds are painted on the sky. From up high the game shows land or sky, never clouds below you.
- **Mountains.** The preview's peaks are 600 to 1,500 units. The game's are two to three times taller, so in the game a nearby mountain fills much more of the view.
- **What the tilt follows.** The preview tilts for your height over level ground. The game tilts for the picture's own height over the ground under the camera, smoothed. Over a mountain the game tilts a little less; over the sea a little more.
- **The ease.** Both tip down at most 4 degrees a second and come back at most 12. The game's start and stop are gentler (it speeds up and slows down rather than switching on), and coming down it comes back sooner (it smooths a falling height over a quarter second and looks half a second ahead in a dive). So on a dive the preview keeps the ground away a little longer than the game.
- **The wider lens** is shown the same cheap way in both (the fighter at about two thirds), so the two agree.
- **The landscape** is made up in the preview; these stills are the game's.

## How they were taken (for the team)

- A scratch copy of main in Orb's full state (`node tools/orb-state.mjs`) with a scratch scene in `render/tools/flash_capture.gd` (not committed). The scene holds both players still, side by side, at a chosen place and height.
- The tilt dials (`SplitRig.ht_cap`, `ht_horizon`) are set as your keys set them. The wider lens sets the render camera's lens and leaves its distance alone.
- Taken with `tools/machine/capture.mjs frames` in the capture hook's scenery mode, 1280 by 720, each still after the tilt had settled. Tilts at each still are logged in the scratch runs.
- Places on planet 7: small planet x 4000 (town), 34000 (coast), 54800 (hills); standard planet x 29200 (town), 1600 (coast), 77600 (hills).
