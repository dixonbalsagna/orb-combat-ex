# View Toy

A prototype for trying the camera's choices when a fighter flies up high, kept outside the game like the ground toy. Made with AI assistance (Claude). The Executive Producer asked for it on 18 December 2026, after Orb said of the view: "I'd like to see some approaches that best show off the landscape".

**Open `index.html` by double-click.** Nothing to install, nothing from the internet, and it keeps nothing when it is closed. It is for the team and Orb's friends by file; it is not for a public page.

It is a companion to Camera's stills from the game, not a replacement: Camera's stills show the game's own land, and this lets the same choices be felt by dragging.

## What it shows

- **A true globe** with a made-up landscape on it: fields, forest, a city and towns, a snow ridge, a coast, clouds.
- **The game's camera,** by Camera's own numbers: the lens, the distance, where the fighter sits in the picture.
- **Five ways the camera can behave as you climb:** level, the tilt at each of the three steps on your developer key (22.5, 30 and 15 degrees, in the key's own order: your copy starts on 22.5), and the tilt with a wider lens up high. A sixth, "Your own", has two sliders.
- **How much ground the tilt keeps,** at the three steps of your other key.
- **Both planet sizes.** The small planet loses its ground much sooner.
- **The ease.** The tilt moves no faster than the game lets it, so on a fast climb the ground drops away and comes back.

## What to try

1. Press "Fly up" with "Tilt to 22.5" chosen and watch the ground. Then "Come down".
2. At "30" body heights, press each camera choice in turn. Keys 1 to 6 do the same.
3. Drag the picture up and down slowly, then fast.
4. Choose "Your own" and push "Most it tips" until you like what you see from 50 body heights. The number is what Camera needs.
5. Switch to the standard planet and fly up again.
6. Drag sideways to fly along the ground and bring another town or the coast behind you.

## What is the game's and what is made up

- **The game's, and checked against its files:** the tilt's rule (enough to hold the horizon at a set place, up to a cap), its three caps and three "ground kept" steps, its speeds, the lens, the camera's distance, the two planets' sizes.
- **Close to the game's, by my own sums:** where the horizon sits and when the ground leaves. Against Camera's measured figures:

| | Small planet | Standard planet |
| :--- | ---: | ---: |
| Level: ground leaves at (Camera measured about 10 and 15 body heights) | 10 | 15 |
| Tilt to 22.5, where your copy starts (Camera's sum: about 48 and 88; its check holds ground to 50 and 90) | 50 | 89 |
| Tilt to 30 (Camera's check holds ground to 70 and to 120, the highest it measures) | 77 | 140 |
| Tilt to 15 (about 29 and 53; held to 30 and 50) | 31 | 54 |
| Tilt to 15 with the wider lens (about 48 and 88) | 52 | 92 |

  The toy runs a little generous, by up to a tenth. The game's camera does more than this one (a smoothing with a dead band, a look-ahead coming down, a limit on how fast the tilt gathers speed).
- **Made up, all of it mine:** the landscape. It is not one of the game's planets and has none of its places. The heights of the city's towers, the town's chimney and the peaks follow Art's skyline targets (`docs/art/skylines.md`), and the haze and the three-step slope shading follow Art's depth targets (`docs/art/ground-depth.md`); everything else about the land is a guess at what would be worth looking at. The clouds are mine too: the game has none like them.
- **Not the game:** no fighters, no fight, no damage; the picture is worked out on the processor, a band at a time, and is rough while it moves.

## The numbers behind it

- The camera: a 30-degree lens top to bottom, 1166 units in front of the fighter, the fighter at 0.7 of the height from the top standing and 0.55 once climbing. A fighter is 75 units tall.
- The planets: the small one has a radius of 13038 units, the standard one 24446. Both are true globes, so the horizon sinks as you climb.
- The tilt: just enough to hold the horizon at 0.8, 0.75, 0.85 of the height from the top (three steps), and never more than its cap. Near the ground it is 0.
- The tilt eases: it tips down at most 4 degrees a second and comes back at most 12, following your height smoothed over 0.8 s.
- The wider lens: from 30 to 45 degrees between 8 and 30 body heights, with the camera kept where it is, so the fighter is drawn smaller.
- On the small planet, with the horizon held at 0.85, ground stays in the picture up to about 10 body heights (Level), 50 body heights (Tilt to 22.5), 77 body heights (Tilt to 30), 31 body heights (Tilt to 15), 52 body heights (Tilt to 15, wider lens up high).
- On the standard planet, with the horizon held at 0.85, ground stays in the picture up to about 15 body heights (Level), 89 body heights (Tilt to 22.5), 140 body heights (Tilt to 30), 54 body heights (Tilt to 15), 92 body heights (Tilt to 15, wider lens up high).
- Haze, in flat steps by distance: past 750 units 12%, past 2000 units 28%, past 5000 units 48%, past 12000 units 70%, toward the sky's horizon colour.
- Heights, from Art's skyline targets: a city's tallest tower 1290 units, a town's chimney 900, peaks 600 to 1500.

## Rough edges and open questions

- **"A little more ground" tips sooner.** With the horizon held at 0.75 the toy's tilt starts at about 2 body heights on the small planet and 4 on the standard one. At your copy's start (0.80) it is about 3.5 and 6. So on that step a fight just off the ground is already a little tipped in the toy. The game's camera smooths and has a dead band, so it may not show; Camera would know.
- **The haze counts distance along the ground from under the camera,** not along the line of sight, so the land straight below stays crisp from high up. Art's targets say "ground distance" and were drawn for a low camera; from 50 body heights the other reading washes the whole view pale. Art's to rule.
- **The wider lens is shown the cheap way:** the camera stays where it is and the fighter is drawn at about two thirds of their size. Camera's page describes the other way (the camera moves in to keep the fighter's size, and the land behind swells as the lens changes). The toy doesn't show that.
- **"Your own" goes past what Camera has offered,** to 45 degrees and a 60-degree lens, so Orb can find where it stops looking right. A number Orb likes there is a question for Camera, not a decision.
- **One screen only.** A split screen's halves stay level in the game until each half can tilt separately; the toy doesn't show a split.
- **The towns are tall on purpose.** Art's targets make a town's houses several fighters high so that they read from 6,000 units. Close up they look outsized.
- **Not tried:** Firefox, Safari, a touch screen, a controller.

## Files

| Path | What |
| :--- | :--- |
| `index.html` | The whole toy: the sums, the land, the drawing and the page, in one file |
| `check.mjs` | Checks the toy with no browser. `--shots <folder>` also writes a picture of every choice at four heights on both planets |
| `stills/` | Pictures of the page, taken in headless Chrome through the team's guarded launcher |

    node prototype/view-toy/check.mjs

Run it after any change to the toy. It reads the numbers above out of this page, and the caps, steps and speeds out of the game's own files (`render/camera/camera_params.gd`, `data/dev/dials.json`), so it fails if the game's camera moves on and the toy doesn't.

## Checked

- `check.mjs`: 4,545 rows pass. Most are the tilt tried at every body height from 0 to 120, for each cap and each "ground kept" step, on both planets: it is 0 near the ground, never over its cap, never less as you climb, and holds the horizon where asked while it has room.
- The sums are held to Camera's measured figures: where the horizon sits standing, when ground leaves a level picture, how high each cap keeps it, the fighter at 12% of the height, and the wider lens worth about the 22.5 cap.
- The caps, the steps and the tilt's speeds are read from the game's own files and must match.
- Twelve deliberate breaks of the toy were each caught by a failing row.
- Seen in headless Chrome only, at 1400 by 900. Nobody has dragged it by hand yet: how smooth it feels while moving is untested.
