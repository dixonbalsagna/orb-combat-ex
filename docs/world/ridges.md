# Orb's ridges: rubble heaps drawn as long strips in depth

World & Environment, 2026-12-14. For item 1 of [Orb's playtest](../ep/reviews/orb-playtest-2026-12-14.md).

## The cause

**The ridges are the rubble of knocked-down houses, not the crater.**

The sim's ground is one line across the planet. A fallen house adds its heap to that line, on the fighters' plane (`WorldStructures._heapRow`). To fill out the depth, the renderer carries each column's heap, **at full height and unchanged, all the way from the fighters' plane to the far face of the fallen house** (`GroundField._rubble_depths` and `heap()`, and `heap_at()` in `ground.gdshaderinc`). A shape with the same cross-section over that whole distance is a ridge running away from the camera. The tile ground draws it to 520 units behind the plane, about 7 body heights, into the first block of houses. It is tinted the light rubble brown in three hard steps, which is the crumbly surface in Orb's screenshots.

It is made worse by one fault: **houses too far back to add any rubble still stretch other heaps.** Only rows 0 and 1 add to the ground (`RUBBLE_ROW_MAX`), but the depth range is taken from every fallen house over the column.

**The EP's guess** (a crater cut into the line and drawn through every depth row) is **not it**. Craters are drawn as round bowls. The shape of the guess is right, though: a one-line shape drawn through depth. The thing drawn that way is the heap.

This goes against Orb's standing word on impacts ([vision.md](../ep/vision.md), 29 September): "localised in depth, not slots through the whole ground strip".

## The proof

On Orb's seed (11762653, Planet 7, generator 3, 2,560 columns, build f53caca6 in Orb's full state), headless, using the renderer's own `GroundField`. A crater and two blasts were dealt to the busiest street near the start, as a heavy send's landing does. **It is a posed scene, not Orb's match**, and the pictures are my own plain drawing of the ground's numbers, not the game's renderer. No fighters or houses are drawn. Its heaps are low (38 units at most); Orb's are taller.

| Picture | What it shows |
| :--- | :--- |
| [top-down.png](img/ridges/top-down.png) | From above, the far side at the top; the dark line is the fighters' plane; white boxes are the fallen houses that added rubble. **The rubble runs as strips from the far edge, through the plane and past it** |
| [drawn-today.png](img/ridges/drawn-today.png) | The ground from the front and above, as carried in depth today: brown strips running back |
| [drawn-as-mounds.png](img/ridges/drawn-as-mounds.png) | The same ground with the heap falling off from the plane at the sim's own steepest heap slope: **the strips are gone**, the sim's line is unchanged. It shows the plane's mound only, not the footprint's (fix, line 2) |

12 columns held a heap of 20 units or more, and all 12 were carried more than 4 body heights in depth. 4 of them were stretched past the furthest front-block house, by a house that adds no rubble. Numbers in [probe.txt](runs/ridges/probe.txt); the script is [probe.gd.txt](runs/ridges/probe.gd.txt).

## Was it reported before?

The nearest report on file is **PR-039** (8 November, `qa/known-bugs.md`): "a distorted landscape", still marked **not explained**. I can't confirm it is the same thing: its stills show the split-screen line and nothing I could match. The plateau has been in the renderer since rubble heaps first went in (d43f86b75), so it would have been there to see.

## The fix (a plan; every line is Rendering's)

| # | Line | Change | Owner |
| --: | :--- | :--- | :--- |
| 1 | `GroundField._rubble_depths` | Take the depth range only from houses that add rubble (row 1 or lower); keep the footprint's own range, not stretched to the plane | Rendering |
| 2 | `GroundField.heap()` and `heap_at()` | Two mounds in place of the flat strip: one on the plane falling off in depth (1 at depth 0, so the sim's line stays exact), one over the fallen house's footprint so it still leaves its rubble where it stood | Rendering |
| 3 | the ground check | The plane's row unchanged bit for bit; CPU and shader agree | Rendering |

- **Nothing changes in the sim,** so the golden can't move and there's no World park.
- **Feet and props** off the plane follow the same CPU twin, so they move with the drawn ground.
- **Look gate:** it changes what's on screen, so it ships with a side-by-side on the web build and both flash modes (ADR 0010). My pictures are not that gate.
- **Orb may want some of this kept:** the plateau was built so a levelled house's rubble fills its footprint and the street in front. Line 2's second mound keeps the footprint; the street between gets much less.
