# The drawn look: the next test

For the EP. Research, 2026-12-22. **A plan only. It starts if Orb says the fighters may lose their facets.** Results so far: [cel-shading-technique.md](cel-shading-technique.md).

**Three questions.** Does the look hold in a punch and a fast flight? Does Flat with a face do most of Inked's job for less work? Can we afford it with a full Pile-On on screen?

**Build first, in scratch.** Flat and Inked on today's mesh, shaded from the outline's own direction (only Flat has been drawn that way). The four drops. The face on its own switch, which gives us Flat with a face. One switch on the real fighter, so the game's own scenes can draw each look.

## Pictures: one window run

Today, Flat with a face, and Inked, at fight size (158 pixels) and close up (288).

| Scene | What could go wrong |
| :-- | :-- |
| A straight punch, every drawn frame | The shade kinks at the elbow, or a patch flips |
| A fast flight with a roll and a turn back | The light stays put on screen, so the tones may swim as the body rolls |
| Both again in the real game, effects on | The look is lost under the hit light |

- **A new flicker read.** The old one compares pixels, and a punch moves the arm too far for that. This one follows each triangle and counts those that change tone and change back within three drawn frames. It needs no window. Shading from the facets is its control and must fail.
- **If the elbow kinks badly,** the separate shading direction comes back, and the second mesh with it. That's the only reason to pay for it.

## Frame time: 12 bench runs, about 20 minutes of the window line

Today against Inked, the dearest look, three pairs each, on built programs:
- **Two fighters:** the game's own `--bench`.
- **A full Pile-On, 13 bodies:** Performance's two-player town scene ([method](../perf/copy-reading-2026-12-22.md)). Its runs of one copy differ by about 0.2 ms, so a smaller cost won't show.

**The catch:** the development machine's card is so fast that a whole frame takes it 0.07 ms. "No difference" would clear the processor's side and say little about a weak card. I'd add one read of 13 bodies drawn very large, for a cost per pixel. It would still be an estimate.

**Who:** Rendering reads the shader patch, Performance runs the benches, Tools updates the window list, Art sets the chin shadow and the face. **Tokens:** 0.6M to 1M, a guess. **Left out:** other fighters, moods, seams and hand painting.
