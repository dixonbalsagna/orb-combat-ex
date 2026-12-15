# pitch-ease and reveal-high: Rendering's look gates (2026-12-15)

Camera's `docs/camera/pending/pitch-ease/` (sha1 `28526347fd2d`) and `docs/camera/pending/reveal-high/` (on top of `orb-dials`), each on calm-panes' second version (123c71d1) and its grant, on main `507ead73c`, in Orb's full state. Trees: `P0` = main + calm-panes, `P1` = + pitch-ease, `P3` = + orb-dials + reveal-high. Web builds; the two staged scenes are `staged-scenes.patch.txt` (scratch, in `render/tools/flash_capture.gd`, not for landing). Camera re-cuts the stack on calm-panes v3: the camera code of these two is unchanged by that, but read them again on the re-cut if its lines move.

## Where they change the picture

Camera recorded tick by tick (headless, the one-player clips' own scene, pad and seeds 1 to 10, 1,500 ticks each), main + calm-panes against each:
- **pitch-ease** changes 1 fight of 10: seed 1 (the `pileon-town-*-1p` clips' fight), ticks 117 to 185, by at most 2.6 units of the camera's height, about 3 px, for an angled shot of 0.6°. The scripted pad seldom brings an angled shot.
- **reveal-high** changes none of the ten: the highest any of them flies is 22 body heights, and not fast.

So each is read on a staged scene as well, the way Camera's own rows stage it.

## pitch-ease: LAND

- **Staged** (`pitchstep`): the town clip's fight, with an angled shot of 8° brought in at tick 400 over 27 ticks and taken out at 520 (pile_calm_check's angle row, live). Without pitch-ease the picture takes the step to the shot's height in a few ticks; with it, it settles over about half a second. By tick 450 the two are the same picture; while it comes in they differ by a few pixels (41% of the picture at tick 420, 11% at 440). **The fighter is never near an edge in either, and it doesn't read late.**
- **Flash, both modes, both sizes**: the town clip (seed 1, 1,500 ticks) and the staged shot (700 ticks) read **exactly as without it**: 2 at 960x540, 1.5 at 1024x768, all PASS.
- Pictures (git-ignored): `docs/rendering/img/pitch-ease/angle/` (loop and stills, ticks 396 to 470; left without, right with).

## reveal-high: the look is better; one flash reading for Camera

- **Staged** (`highfly`): player one flown at 5,000 units a second, level at 8 body heights (ticks 0 to 89), climbing to 60 (90 to 329), level at 60 (from 330), over the first town. Frames differ only while he climbs past 20 body heights (ticks 150 to 330). **Without reveal-high the picture has opened out and he is a speck; with it the picture has come back in and he is fight-size** (`docs/rendering/img/reveal-high/climb/`, git-ignored: loop and four stills; left without, right with). Level at 60 the two are the same picture: in this staging neither opens a reveal up there, so Camera's row at 60 (the old way opening and tilting 6°) isn't shown by it.
- **Flash**: 960x540, both modes: 2 with it, 2 to 2.5 without, PASS. **1024x768: 3.5 with it in both modes (FAIL), 2.5 without (PASS).** The stretch is frames 128 to 187, as he climbs from about 16 to 29 body heights: the reveal closing brings the picture in, and the town's towers sweep past at 5,000 a second drawn bigger (seven changes in the second, 3 to 10% of the picture each).
- For Camera: is closing the reveal over the town at that speed what we want? Two things to try: close it more slowly, or measure the ceiling from the tallest thing under him rather than the ground. Orb's own high flight was far higher (to 155 body heights), where nothing is under him in the picture, so Orb's case is likely clear of this; my staging is the harder one.

## Re-read on Camera's re-parked stack (2026-12-15, 05:15 to 06:00)

The stack on main `04cfa6272`: calm-panes v3b `30c25cab`, the grant, pitch-ease `2af1a520`, orb-dials `69da5e37`, reveal-high `012e14df` (reworked: no reveal STARTS above 20 body heights; one under way plays out as with the ceiling off), curve-one `31b422a2`. Orb's full state, the staged scenes above (and a third, below).

- **pitch-ease**: its five added code lines are the ones read above, only rebased; not read again.
- **reveal-high, the staged climb** (the reveal starts low and he climbs through 20 body heights): **frame for frame the same as the ceiling off**, and the same flash readings, all PASS (2.5 at most, both modes, both sizes), with curve-one and without. The 1024x768 fail of the first version is gone.
- **reveal-high, a flight that starts high** (`hfhigh=1`: held at 60 body heights for 120 ticks, then flown at 5,000 a second, level): with the ceiling off a reveal opens up there, the picture opens onto sky and he shrinks; with it, he stays fight-size and the town's tops stay in the picture (ticks 210 to 390; `docs/rendering/img/reveal-high/start-high/`, git-ignored, left off, right on). Flash at 1024x768, both modes: the same with and without, 2 and 1, PASS.
- **curve-one, a quick look** (the staged climb with and without it, both on the whole stack otherwise): the picture shifts a little all through the climb (2 to 26% of its pixels differ, by small amounts), the player never lost; flash all PASS (2.5 at most, both modes, both sizes). My climb tops out at 60 body heights on the medium planet, where the curve puts a body only about 18% further from the middle than the flat sum; Camera's case (100 to 150 body heights on the small planet) isn't staged here.

**Verdict on the re-parked stack: reveal-high and curve-one can go in;** pitch-ease as before.

## Scratch

This session's scratchpad `c4/`: trees `P0`, `P1`, `P3`; sites `site-P0-ps`, `site-P1-ps` (with `pitchstep`), `site-P1`, `site-P3` (with `highfly`); headless camera records `c4/out/cam1-*`; captures `c4/cap/ps-*`, `hf-*`, `pe-*`; readings `c4/out/ana.txt`.
