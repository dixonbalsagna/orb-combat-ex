# skid-slabs: the slabs and dust of a skid, following the body (off; compiled, rows pass, never seen)

The throw's slabs, without waiting for World's cut to reach the body. The picture follows the journey itself: the touch point (`fighter.slideX0`), the distance slid (`slideD`) and where the body is now, while the match cuts the trench behind. Page: [ground-breaks.md](../../ground-breaks.md), "A skid that tears a trench".

**Status:** off by `data/vfx/skid.json` `enabled` false (off: the hub holds none, nothing is drawn). Its own rows pass headless (22 Dec 02:03). Not seen on screen, no flash reading, the full effects_check not run with it. **The rows write the slide's fields by hand.** My attempt to drive the sim's own slide from a posed fighter ended after one tick, so it is not proven in a match.

## The one step list, for eye and ear (`render/vfx/skid_steps.gd`, `VfxSkidSteps`)

Pure, no drawing. `var tr := VfxSkidSteps.new()`, `tr.begin(touch_x, family)`, then once a tick `tr.advance(slideD, dir, speed, tick, family)`, which returns the steps passed this tick (`k`, `x`, `s`, `u`, `tick`, `ground`). Audio can use it as it stands, so a slab and its sound come from the same entry.

| Thing | Value (data/vfx/skid.json) |
|---|---|
| Spacing at full speed | 4 body heights of 75 units (300), every ground family; Audio's per-rock spacings wait for the planet to say which rock |
| Closing as it slows | to 0.55 of that: `base x (0.55 + 0.45 u)`, `u` = speed / 3600 |
| Never closer than | 6 ticks (0.1 s; Audio asked 90 ms). A step skipped for this keeps its number |
| First step | one full spacing after the touch, so a short bump raises nothing |
| Most per slide | 24 |
| Families | rock, soil, sand, mud, ice, paving, from the ground under the body |
| Sound against picture | the step's tick is Audio's crack; the slab drops to rest 5 ticks on (83 ms), the thud |

## What a step raises

- Behind the line, at the far edge of the trench (width by tier: 3.1, 3.7, 4.6, 5.9 body heights): one slab that hinges up, drops to about 30 degrees and stays.
- In front of the line: a flat plate only, no taller than a tenth of its depth (Camera's rule).
- Every third step: a loose lump.
- While it is fast (`u` 0.15 or more, not on mud or ice): a low bow of dust one body ahead, behind the body in depth. Reduced mode halves its size.
- A skid on the feet raises nothing (two lines, never a trench).
- Nothing is placed ahead of the body. One MultiMesh, one draw call, at most 192 pieces.

## Apply

`git apply docs/vfx/pending/skid-slabs/skid-slabs.patch`, **or**, if [rocks-from-ground](../rocks-from-ground/README.md) is applied first (both add to the same lines of vfx_hub.gd), `skid-slabs-after-rocks.patch` instead. Schema, map entry and three cases need Tools' grant (validator self-test 10,843 of 10,843).

`render/vfx/tools/skid_check.gd` is its check.

## Not in it, and open

1. The proud failed brake's broken crest, the heap at the stop, the scrapes and the eight rocks' own shapes.
2. The sizes, the lean and the dust are untried by eye. Before on: a clip of a real slide, the side-by-side and both flash readings.
3. The pieces stay until the match restarts or the cap drops them. A piece sits on the ground as it is now; a later crater under it moves it down with the ground.
4. Draw cost not measured.
