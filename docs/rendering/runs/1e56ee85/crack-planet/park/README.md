# crack-planet: the paving cracks keyed to the planet (F5; stacks on far-window)

Rendering, 2026-12-16. File: `crack-planet.patch` (c60bfacbef46), Rendering's files only, LF only. It applies on top of `far-window` (HEAD c7c4f233a plus far-window, checked in a scratch tree). The switch `CRACK_PLANET` (word `crackplanet`) is **off**; off, nothing changes.

## Why

Research's ground-damage survey (2026-12-16, lead 2) found the problem:
- **On the tile ground, the cracked-pavement pattern is drawn from the strip's frame** (`v_px / 70` in `terrain.gdshaderinc`, `v_px` set from the frame at the camera in `tile_vertex.gdshaderinc:77`).
- **While the line holds still, that is fixed to the planet.** In Orb's shots of 355e8646 the course never turned, so this isn't what they saw.
- **In a swing the pattern slides across the pavement,** and Game Design's in-wave turns (83059c300) will make swings common.

## The change

- On the tile ground the pattern is read from the planet direction (`v_q`, as the rubble's stones are), on the cube face its normal is nearest.
- The cell size, line widths and colours are unchanged.
- At the boundaries between cube faces (lines around the whole planet, thousands of units apart) the pattern changes cell. Elsewhere it is a grid like today's, at most about 1.7 times stretched near those boundaries.
- Which pavement is cracked is still the sim's: `S.crack` by column, laid again from the store when the line comes to rest (`WorldStore.layCracks`). So during a turn the cracked area still follows the line's columns until the line comes to rest. That is Simulation's and World's to change if wanted; this park stops the pattern sliding within it.
- Files: `look.gd` (the switch), `main.gd` (the words), `tile_ground.gd` (the uniform), `tile_vertex.gdshaderinc` and `terrain.gdshaderinc` (a few lines in the crack branch).
- Street paint uses the same `v_px` and stays as it is until World rules (the EP, 2026-12-16).

## Look gate, during a swing

- **The scene:** the web build of HEAD a9b9c8b84 with far-window and crack-planet, in Orb's state, F1 and F2 on. A city Pile-On (`mashcity`), reduced flashing, 1280 × 720. Two scratch page words set it up:
  - `crackit` carves a cracked strip of pavement under player one at tick 40, as a knockback slide on paving does, through the sim's own `WorldCrater.carveSegment`;
  - `turnshow=4` turns the drawn line 4 degrees a second about player one from tick 120, as a swing turns it.
- **Pictures:** in `docs/rendering/img/crack-planet/`, git-ignored because they show fighters:
  - `crack-planet-t00118.png` to `-t00240.png`: F5 off on the left, on on the right;
  - `crack-planet.gif`, ticks 100 to 240;
  - `crop-t118.png` and `crop-t240.png`: the cracked strip, off above and on below.
- **What differs:** the two sides differ only in the cracked strip (11,000 to 17,000 px). The pattern looks the same, with the same cells, lines and colour; only where its cells fall changes.
- **What I did not measure:** that the pattern no longer slides during the turn. That follows from what it is read from (`v_q` is the planet direction; `v_px` came from the turning line's frame). The turn is in the GIF, but at the picture's size the faint pattern is hard to follow against the moving camera, so I can't show the slide in a still.
- **Flash:** a build with F5 on (and F1, F2), in Orb's state, both sizes, 4 readings each. mashcity normal and reduced PASS 1; rushcity normal and reduced PASS 2. These are the same as without F5. The captures ran at 7 to 11 frames a second (valid under RL-131).
- **Headless:** `tile_check` with `--crackplanet`: 0 failed. The other checks never draw a pixel, so they can't see it.
