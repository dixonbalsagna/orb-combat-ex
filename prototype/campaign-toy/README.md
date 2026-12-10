# Campaign Toy

A prototype of the game's menus and campaign screen, kept outside the game like the character toy, so the screens can be tried and tested before the alpha build takes them. Made with AI assistance (Claude). Asked for by Orb on 10 December 2026.

**Step 1 (today): sketches only.** There is no toy to open yet. The folder holds three sketches of the campaign's planet map and the script that draws them.

## What is here

| Path | What |
| :--- | :--- |
| `sketches/map-a-band.svg` | Direction A: the ring you are flying, unrolled and seen side-on |
| `sketches/map-b-globe.svg` | Direction B: the whole planet as a ball of dots, with each episode's trail |
| `sketches/map-c-cards.svg` | Direction C: three episode cards over a small flat map |
| `sketches/map-b-globe-planet-12-medium.svg` | Direction B on a second planet, to show a new seed gives a new map |
| `sketches/sample-arc.json` | The made-up campaign shown on the sketches |
| `tools/make-map-sketches.mjs` | Draws all of the above |

Open a sketch in any browser. What each one is for, and which I would pick, is in `docs/ep/proposals/menus-campaign-map-directions.md`. The screen map, the one-page primer and the test plan are beside it (`menus-campaign-*.md`).

## Drawing them again

    node prototype/campaign-toy/tools/make-map-sketches.mjs
    node prototype/campaign-toy/tools/make-map-sketches.mjs planet-12-medium

No install, no browser, nothing from the internet. The script reads one of World's planet files in `docs/world/campaign-map-data/` and writes into `sketches/`. The same planet and seed always give the same pictures. A second planet's files carry its name at the end; only its globe is kept in the repo.

## What is real and what is a sample

- **Real, from the generator:** the land, every city and town and its position, the peaks, the three rings a match can open on with their ground and skylines, and the places each ring passes.
- **A sample, made up by the script from a seed:** which places were flown to, who won, which places are worn, where the two players are, and whose home is where. In the game these come from the campaign's saved state.
- **Names:** the generator holds none. Planet 7 keeps nine names that World and Legal have agreed. Every other name on a sketch is a placeholder borrowed from the old proposal list in planet 7's file, and each sketch says so along its foot. A placeholder is not that place's name.

## Rules the sketches keep

- A meaning is a shape and a word, never a colour alone.
- A place is standing, damaged or fallen. Nothing counts people.
- Nothing is drawn on a fighter: these are menu screens.
- No fades or dissolves are implied. The toy will slide and turn, eased.

## Not for a public page

The sketches and the toy are not on the game's site, are not linked from it, and are not sent to anyone until Orb and Legal say so.
