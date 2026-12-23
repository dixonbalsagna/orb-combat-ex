# The heap a stopped body lies against

Game Design's page is [ground-that-breaks.md](../design/ground-that-breaks.md), section 1.9: a heap shoved up past the trench, taller than its raised edges, and the body lies against it.

Switch: `enabled` in `data/render/slide-heap.json` (off). It needs World's trench and the crater bands. The page words `slideheap` and `noslideheap` turn it on and off for one run.

## What you see

- **Loose earth:** the place's own second layer (Art's tones in `data/render/crater-bands.json`), lit by which way each side faces, like the wall of the trench beside it. Without the switch it's concrete's grey with a checkered pattern and a soft edge.
- **It lies right across the end of the trench, as wide as it.** World's heap is a round cone, and at half its height it's only a bit over half as wide. The ridge runs out to the trench's edge on both sides, a little lower at its ends (0.8), which are drawn back round the trench's pointed end by one body height.
- **A hard, slightly broken edge,** by the crater bands' own rule. No pattern, paving or lane line runs over it.
- **A fallen building's rubble is as it was.**

## How it works

It's a picture only. World's record doesn't change, and nothing in the match reads the ridge. On the line the body slid along, the drawn heap is exactly World's, so whoever stands there stands on what the match has. Beside the line it's higher than the match's by up to the heap's own height.

- **Which heaps:** World writes a building's heap at that building's own planet point, number for number, and a body's where it stopped. So a heap at no building's point is a body's.
- **Which way and how wide:** from the pieces of trench World cut in the same tick as the heap (`RenderSlideHeap.shape`). A heap with none stays round.
- **On a draft tile** (the copy of a wider tile that stands in while the trench opens) the heap is laid at the draft's own points. A wider tile's points are 128 units apart, too far to hold its shape. This is why today's heap looks different from throw to throw.
- **A later crater** takes it away by World's own rule.

## The check

Rows 9 and 10 of `render/tools/ground_marks_check.gd`: a building's heap and a body's side by side, and a heap at the end of a trench, on the line, at the trench's edge and on a draft.
