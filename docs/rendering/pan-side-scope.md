# The pan side of aiR107 and ai104: a scope note

Rendering, 2026-11-30, at the EP's word after the night-contrast trial: (b), leave the sky.

**Method.** Paper and readings only; nothing was built. Main is 1f401fbe, the night trial's main clips, Reduce flashing unless named, 960x540. The tools:

- Camera's `turn_share.js` (`docs/camera/runs/23aa0098/signaturedummy/`): it splits each tick's turned pixels into camera and rest, then re-counts each part.
- Tools' detector, traced tick by tick.
- Two captures with the existing `?nofore=1` word.
- A headless sim reading.

Record: `docs/rendering/runs/1f401fbe/pan-side.txt`.

## 1. How much is camera motion

| Window | All | Camera only | Rest only |
| :--- | ---: | ---: | ---: |
| aiR107, reduced | 4 | 0.5 | 3 |
| aiR107, normal | 4 | 0.5 | 3 |
| ai104, reduced | 4 | 3 | 2 |
| ai104, normal | 3 | 3 | 1 |

### aiR107 is not a pan

On the counted ticks the camera is still (the estimator finds no shift or zoom). The big turns are the lit near hillside (Y 0.13 to 0.18) changing shape against the sunset's dark top (0.010) at a still camera:

- **Tick 78:** a wide band along the hill's edge darkens at once, 42,000 px.
- **Ticks 96 and 97 (window ticks 3036 and 3037):** about half the hill turns to sky in two ticks, 51,000 px. A traced pixel reads 0.130 until tick 93, flashes to 0.308 at 96, then sky (0.010) from 97.
- **Tick 113:** the hill comes back, about 24,000 px brightening.

A headless reading of the sim shows a crater carved under the grounded fighter at 3032 (the ground under him goes from 1508 to 1232), four ticks before the hill goes. The camera's eased fighter-plane low holds at 396 throughout.

**What it isn't.** The one tone in front of the plane isn't it: with `?nofore=1` the window still reads 4 (5 at the area threshold 15% lower).

**Limit.** The estimator misses some one-tick re-framings. It catches tick 98 (86 px and 4% zoom) but not 113. So the camera's true share is a little above 0.5. The rest still dominates.

### ai104 is led by the camera

The left pane tracks the fighter close:

- zoom steps of 2 to 4% a tick across ticks 62 to 94;
- pans of 64 to 72 px a tick at 115 and 116;
- all over a dark tower facade (0.02 to 0.05) and pale dusk ground (0.28).

The rest is two things:
- the tower's fall at ticks 70 to 80;
- a row of windows lighting at once in the right pane at 102.

## 2. Is there a draw-side lever that keeps each region's brightness?

### aiR107: probably yes, and it's Rendering's, but one reading is needed first

If the hill goes because the foreground rule's cap drops, the lever is timing, not brightness. The cap keeps the near ground below the sight line to the fighter plane. The fix would be:

- the cap may fall at once, so nothing hides the fight;
- but it rises back over more than the analyser's 1 s memory.

The fall is then one change, and the return is too slow to count. No region gets lighter or darker; only when the hill's outline comes back changes.

**Not proven yet.** I haven't proved whether the hill goes because of the cap or because the sim's ground under it was carved. One scratch reading would settle it: the cap's profile per column across ticks 3030 to 3060, or the cap's rise frozen. If it's the crater itself, the lever moves to how fast a crater is drawn opening (the crater look: Rendering, with World's timing).

### ai104: no, not without a look change

The only draw-side tool for facades sweeping past is the pan haze (`RenderLook.PAN_HAZE_*`). It melts windows and edges toward the sky during fast travel. It ships off because it changes how a town looks in a rush, and it's close to the fades Orb rejected.

The camera's own zoom and pan rate in an open pane is the narrow lever, and that's Camera's. It's separate from split-open-ease, because the split was already open here.

## 3. ai104's falling building: the fall, not the ground

Traced pixels show the fall:

- the dark tower block (0.017 to 0.046) covers the pale ground (0.28) for ticks 70 and 71;
- at 72 it's gone in one tick;
- a pale slab (0.23) and the ground and pink tower behind it take its place.

That's one down-and-up pair, and it's 3.2x the area threshold.

**The lever is in the fall.**
- **What to change:** draw the block going down over several ticks, carrying its own dusk-shaded value, instead of swapping to a pale slab in one tick. The reveal then pools into one change.
- **Who owns it:** the fall's timing is Simulation's or World's (`sim/world/structures.gd`, the `buildingFall` event's mode and delay). Its drawing is VFX's (`render/vfx/debris.gd`).

**The pale dusk ground isn't the lever.** World's ground would have to drop from about 0.28 to about 0.13 to get the swap under the line. That's a surface-wide shift across every dusk city.

## Suggested routing

- **aiR107:** Rendering. One scratch reading first, to tell whether it's the cap or the crater. If it's the cap, a slow-rise cap with the full proof.
- **ai104, camera:** Camera, the zoom and pan rate in an open pane.
- **ai104, fall:** VFX, with Simulation for the fall's timing.
- **ai104, window lights:** whoever owns lights coming on at dusk. The 102 event is small (2,830 px in its densest window), so it's low priority.
