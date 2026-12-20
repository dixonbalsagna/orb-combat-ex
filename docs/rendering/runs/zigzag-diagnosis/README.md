# The zigzags on the small planet: the cause, four fixes, and why none lands yet

**RETIRED 2026-12-20: never to land.** The small planet's zigzag diagnosis and its held fix (over the flash gate in normal mode then), kept so the work isn't lost.

Rendering, 2026-11-29, at the EP's word (VFX's report: pale zigzags on the small planet, collapse around tick 395). **Do not land `street-face-v4.HOLD.diff`.** It removes the zigzags and looks right, but it puts small collapse over the flash gate in normal mode. It is here so the work isn't lost.

## The cause (proved)

The pale W shapes are **street paint**. Five scratch debug passes on main narrowed it down:

1. Not the crater look (its branches painted in flat colours: the Ws aren't any of them).
2. Not the beam scar (the W colour #b7af98 is no biome's scar edge).
3. Not the fore hold (the ground under the Ws isn't held).
4. Not the biome border band, the facet tone, the rock share or the slope.
5. A snapshot of the colour at eight stages of the terrain fragment: the Ws first appear at the street-paint stage.

The near ground draws a stretch of street as a tall, nearly upright face. That ground's own slope (`v_grad`) is small, so the paint passes its "not on a slope" test. On that face the depth the paint is laid by barely changes from top to bottom. A centre line, a parking-bay mark or a kerb/walk/lot edge at one depth therefore zigzags up and down the face along the mesh's triangles.

Pictures (git-ignored, `docs/rendering/img/sizes/zigzag/`): `debug4-stages-small-t395.png` (the eight stages), `debug2-small-t395.png` and `debug2b-small-t395.png` (border, tone, rock, slope), `debug3-small-t395.png` (last colour writer), `debug-small-t395.png` (crater branches, dent, hold).

My first fix (the fore hold worked out per pixel, and held water cut per pixel) was built on the wrong cause and failed its own pairs.

## Four fixes on the right cause, and their readings

All four test the face **as drawn**: the triangle's normal from screen derivatives of the drawn point, against the planet's up. All four keep golden identical, pass the render gates and leave medium collapse and a city street run pixel-identical. All four remove the Ws at small t391 and t395. Collapse is worst of 4 readings; main 05c68e60 reads small 2 / 2 and medium 1 / 1.5 (normal / reduced).

| Fix | Small normal | Small reduced | Medium normal | Medium reduced |
|---|---|---|---|---|
| 1. No street paint on a face drawn steep (hard cut) | 2.5 (lower area 3) | **3, OVER GATE** | 1 (lower area 1.5) | 1.5 |
| 2. The same on a ramp | | 3 at 960x540 (quick read; main 1.5) | | |
| 3. A steep face keeps the road colour, loses only marks and edges (ramp) | **3, OVER GATE** | 2 | 1 | 1.5 |

Fixes 1 and 2 swap the dark road on that face for light ground, and that band sweeping past in the fast split pan raises the count. Fix 3 (`street-face-v4.HOLD.diff`) keeps the band dark. Its normal-mode rise is narrower:

- Main and fix 3 differ only by the W pixels (0.4 to 0.5% of the picture, in the lower band) at ticks 366 to 368.
- Yet fix 3 gains a decrease at 367 (1.5 times the threshold) and an increase at 368 (3.9 times).
- With main's events at 391 to 398, that is three flashes in the worst second.
- In this split forest pan, the moving pale lines kept that band's change under the threshold, or inside a run that had already started.

Pictures: `street-face-v4-small-before-vs-after.png` (t395, t391: the Ws gone, the band dark as before), `street-face-v4-t366-368-main-vs-fix.png`, `street-face-small-t395-before-vs-after.png` (fix 1).

## What would unblock it

The extra events sit in the fast split pan of the small collapse (ticks 360 to 400), the same kind of stretch as the cause table's code M. When the pan calm (`pan-calm`, Reduce flashing) or Camera's work changes that stretch, fix 3 should be read again; it applies on main 05c68e60 (98 lines, sha1 f1050f2a). Until then the Ws stay, and they only show on the small planet.
