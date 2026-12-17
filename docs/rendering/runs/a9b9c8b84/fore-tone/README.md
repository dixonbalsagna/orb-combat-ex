# FORE_TONE_K reads: 0.55, 0.4, 0.25 (stand-in item 5; the EP, 2026-12-16)

Rendering, 2026-12-17.

**The question:** once F2 holds the ground in front by a rule fixed to the place, can the 55% pull toward one tone come down? How far, before the facets in front read badly in a swing again?

**The answer:** nothing read here goes over at 0.25 (the table below). But the flash set has no swing clip, so the swing half of the question can't be read until Game Design's in-wave turns exist.

## The builds

HEAD a9b9c8b84 with `far-window`, F1 and F2 on, in Orb's state. Three web exports, identical except `RenderLook.FORE_TONE_K` (the share of the one tone in front of the fighter plane): 0.55 (today), 0.4 and 0.25. All reads are at 960 × 540, where the near ground tipped the flight clip before. The captures ran at 7 to 11 frames a second (valid under RL-131).

## Flash

| Clip | 0.55 | 0.4 | 0.25 |
| :-- | :-- | :-- | :-- |
| ai-104, normal / reduced | 0 / 0 | 0 / 0 | 0 / 0 |
| ai-106, normal / reduced | 0 / 0 | 0 / 0 | 0 / 0 |
| pileon-flight-1p (reduced) | PASS 2, area 3 | PASS 2.5, area 2.5 | PASS 2.5, area 2.5 |
| pileon-town-noon-1p (reduced) | PASS 2.5 | | PASS 2.5 |

- ai-104 and ai-106 were the near cap's strobes in October (`docs/rendering/fore-relief.md`). Main has moved on, and they now read 0 at every tone. Staged clips, read once; they show nothing here.
- The flight clip moves between 2 and 2.5 from read to read (far-window's own reads: 2.5, then 2). That is within that spread; no direction.
- The one tone was added for a swing's facet flash (the `fore_tone` comment). There is no swing clip in the flash set, so that case is unread.

## Look

`docs/rendering/img/fore-tone/fore-tone-t00100.png`, `-t00160.png` and `fore-tone.gif`, git-ignored: 0.55 on the left, 0.25 on the right. A one-player Pile-On at the start of wave 1, reduced flashing, 1280 × 720.
- At tick 100 they differ in 86,000 px, all in the ground in front, lower right. At 0.25 that ground keeps a little more of its facet shading; at 0.55 it is flatter.
- The change is subtle. It is not the "give the band in front its ground back" the stand-in wants. That needs the band's own colour and light, not only a smaller pull.

## Advice

- 0.4 or lower is safe on every clip that can be read today.
- Lowering it is Orb's look call. Make it with the stand-in's ground pass, where the band in front gets its own colour and seams, rather than alone.
- Read the swing half when Game Design's in-wave turns exist: a swing clip in both modes at the chosen value.
