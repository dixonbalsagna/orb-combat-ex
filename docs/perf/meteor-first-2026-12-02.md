# The first meteor, with and without the warm-up patch (A-RENDER-08, the meteor half)

Performance and Platform, 2026-12-02, in the EP's quiet window. The staged scene of `tools/meteor/README.md` on 1cdfe064: main, and main + `docs/rendering/pending/warm-clash-meteor/`. RTX, 1280x720, Reduce flashing on, a fresh browser each run, two rounds, order turned round. 4 of 4 valid. Records: `runs/1cdfe064/meteor/`. The clash half is Rendering's record.

## Answer

**The patch removes the first meteor's hitch. By the rule's letter its first frame is still over; I don't think one frame can be judged against that line in this scene.**

| | Median | Limit (median + 4) | Trail's first frame | That frame and the one before, less two medians |
| :-- | --: | --: | --: | --: |
| main, run 1 | 23.3 | 27.3 | **128.8** | +82 |
| main, run 2 | 23.3 | 27.3 | **128.9** | +98 |
| patch, run 1 | 24.2 | 28.2 | 36.9 | +3.4 |
| patch, run 2 | 21.9 | 25.9 | 31.4 | +1.2 |

(ms)

- **On main:** about 130 ms in one frame, both runs: a real hitch of about 80 to 100 ms.
- **With the patch:** 31 to 37 ms, over the limit by 5 to 9 ms. But the frame before it is short (14 to 15 ms), and the two together are 1 to 3 ms over two ordinary frames. That is the sync-off long-and-short pairing (`beam-width-2026-12-01.md`).
- **The scene's ordinary frames cross the limit often:** 95th percentile 33 to 40 ms, with or without the patch.
- **The "worst in the next 90 ticks"** (47 to 62 ms with the patch) is at ticks 330 to 336, where main is slow too: the scene's, not the first use.
- **The view's own time at the first frame is ordinary** (9 to 12 ms).

**For Rendering and the EP:** I read the first meteor as fixed by the patch. If the acceptance has to be met as worded, it needs a pairing-safe form (for example, the frame and its neighbour against two medians).

## Limits

- The capture hook warms shaders by `RenderWarmup`'s list, not behind the notice as a person's boot does.
- A staged meteor (tier 4, set places), one PC, the web build. Not the built-in chip.
- The figures here are from the first-frame mark, not a whole match.
