# speed-lines-heading: a wind mark always runs the way its body moves now

VFX, 2026-12-14. Render only. Built on 58891e15 (render/vfx is the same as Orb's build f53caca6). Apply: `git apply docs/vfx/pending/speed-lines-heading/apply.patch`.
For Orb's note of 14 December (docs/ep/reviews/orb-playtest-2026-12-14.md item 4: "especially when i fly high up there seems to be some distortions in the speed lines") and the stand-in's first VFX item (docs/ep/proposals/fast-but-readable-2026-12-14.md: "a speed line always runs the way its body is moving in the picture").

## The cause

The speed lines Orb sees while flying are VFX's **wind marks**: thin dashes fixed in the world, made ahead of a fast fighter (above 40 body heights a second) and living up to 0.8 s. Each was drawn along **the heading it was made on, for its whole life.** So after a climb, a dive or a turn, the marks still alive stand across the new line of flight. A climb that levels off leaves vertical dashes hanging in the sky while the fighter flies on level. Low down, the scenery hides it. High up the marks and the fighter's ribbon are the only things on the screen, so the lines that don't run the way he moves are what the eye goes to.

Seen on Orb's seed (11762653), tier 4, a climb to 142 body heights, then level flat out: at ticks 126 to 134, just after the climb, 3 to 5 dashes stand near vertical across a fighter flying right; they are gone about 0.6 s later. Before and after: `speed-lines-heading-pair.png` (VFX's scratch folder; the stills show a fighter, so they are not in the repo).

**Ruled out:** the planet's curve. In steady level flight the dashes read 0 to 0.5 degrees from level at every height measured (about 20, 45, 90 and 150 body heights), so the globe ground does not tilt them. I had suspected it first and the measurement says no.

## The fix

`VfxTrailState.hdir`: the heading the marks are drawn on. It is the displacement's direction eased with `VfxLook.MARK_TURN_TAU` (0.06 s) and held while the fighter is slower than the trail's threshold, so what is left of a line doesn't swing about as he stops. `VfxTrailView.mark_dir` draws every mark along it. New marks are still made ahead of him along his heading. Nothing else changes: no fade, no blur, no new effect; lines swing round with the turn over about a quarter of a second.

## Where the speed lines depend on the camera

- Their **direction** is the fighter's own heading from the sim, so it doesn't depend on the camera (this fix).
- Their **place** is in the world, drawn relative to each pane's camera x. On screen a line crosses at the fighter's speed minus the camera's, so a camera that lags or leads speeds them up or slows them. The camera's own pitch does not change them.
- They are drawn only while the fighter is within 1.3 half-widths of the pane's camera, and a line is never longer than 0.6 of a half-width; their width has a floor of 1.5 px at the pane's zoom.
- The globe's curve (Rendering's tile ground) is applied to them in the shader, but at the fighter's altitude it measured as no tilt (above).

## Checks

See docs/vfx/runs/58891e15/speed-lines-heading.txt. In short:

- `effects_check`: 5 new rows (a climb then level flight: marks made straight up, some still alive after the turn, every mark within 2.4 degrees of the new heading from 0.2 s after, held while stopped, a reversal). Control: with the old drawing the "within degrees" row fails at 90.
- Flash readings, both modes, before and after: 0 on every reading, PASS (a dark sky, thin lines).
