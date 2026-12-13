# The campaign toy: accessibility read (2026-12-13)

Accessibility and Localization, for the EP. The toy is `prototype/campaign-toy/`, read at 6229eed2d. The EP took all six musts and all three shoulds; the stand-in has them. **The rule below binds the real campaign screen when it is built.**

## The rule: which map a player gets

**Auto until the player picks, never changed after.**

- **Auto:** the globe, or the flat map when Reduced motion is on. Turning the setting on or off moves a player who has not picked.
- **A pick** (X on a controller, M on the keyboard, or the setting) is kept. Nothing changes it after that, Reduced motion included.
- The other map is always one press away. A picked globe under Reduced motion does not ease: it changes view in one step.

Why not only tell them: under Reduced motion each change of view is a jump of the whole globe (40 degrees a press), which is harder to follow than the easing. The flat map holds the whole planet and never moves. And a player who set the option earlier never visits the row that explains it.

This changes what a Reduced-motion player sees first. Orb picked the globe, so Orb may want to know.

## Must change before it is built

1. **Reduced motion starts on the flat map** (the rule above).
2. **The small globe on the flying screen turns continuously**, Reduced motion or not. Hold it and move it in one step, as the match's planet map does (`planet-map-read.md`, row 9), or leave it out.
3. **City and town marks have no dark edge**, and a town is a 4.8 px white dot among 3.9 px land dots on the flat map (on the globe the land dots are bigger than it). White on ice is 1.1:1, beach 1.4:1, desert 1.7:1. Give both a dark edge; about 8 px for a town and 10 px for a city at 720p.
4. **Flat map labels give the name only.** Add "(damaged)" and "(fallen)", as the globe's labels do; today the state rests on a 5 to 8 px mark.
5. **The flat map's legend** is missing this episode's route (solid), other episodes (dotted) and the next fight (ring).
6. **Letters are not 14 real px in every window.** The small layout holds it below three quarters size. From 960x540 up to 1280x720 the full screen is shrunk: 10.5 px at 960x540, 11.2 at 1024x576, 12.6 in a browser window 1366 wide and 650 high. The toy's check counts layout units, so it cannot see this. In the game: 14 real px at every size from 640x480, and the screen follows Text size with nothing cut to "…" (checklist row V1). The toy has no Text size.

## Should change (small window)

- The Reduced motion panel says to press X on the campaign screen, where there is no map, and says so two paragraphs lower.
- The strip of the ring does not show player two.
- Which places are damaged is not shown, only how many.

## What passes

- **Colour-blind players:** every mark is one white ink told apart by shape, and no meaning rides on colour. The trouble in item 3 is seeing the marks at all, for everyone.
- **The line about the flat map** stays on the Reduced motion row's panel, complete at 1280x720, 800x600 and 640x480.
- **The flat map** never turns or slides.

## Checked and not checked

- Read the code and the stills in `stills/flat-and-small/`; ran `check.mjs` (all checks passed); a scratch script for the letter sizes, the mark sizes and the line. Contrast worked out from the colours in the page.
- **Not checked:** the toy in a browser, any in-between window on screen, a controller, the episode cards' pictures, and no colour-blind person has looked.
