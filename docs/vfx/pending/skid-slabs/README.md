# skid-slabs: the torn plates, dust and touch burst of a skid, following the body (off)

The throw's slabs. The picture follows the journey itself: the touch point (`fighter.slideX0`), the distance slid (`slideD`) and where the body is now, while the match cuts the trench behind. Page: [ground-breaks.md](../../ground-breaks.md), "A skid that tears a trench". Art's target: [rock-kinds.md](../../../art/rock-kinds.md), "The throw".

**This replaces the version committed earlier on 2026-12-22.**

**Status:** off by `data/vfx/skid.json` `enabled` false (off: the hub holds none, nothing is drawn).

Its rows pass. It has been seen in Combat's own throw at tier 3, on World's parked trench (trench-by-force, trench-paths, trench-nose and stay-down): on grey volcanic rock as shipped, and on grass with the two-axis place mask that Orb's copy turns on. Flash pass in both modes on both.

Before and after stills at game size, not committed: `.private/vfx/throw/` (`the-touch.png`, `the-burst.png`, `the-slide-grey.png`, `the-slide-grass.png`).

## The one step list, for eye and ear (`render/vfx/skid_steps.gd`, `VfxSkidSteps`)

Pure, no drawing. `var tr := VfxSkidSteps.new()`, `tr.begin(touch_x, family)`, then once a tick `tr.advance(slideD, dir, speed, tick, family)`, which returns the steps passed this tick (`k`, `x`, `s`, `u`, `tick`, `ground`). Audio can use it as it stands, so a plate and its sound come from the same entry.

| Thing | Value (data/vfx/skid.json) |
|---|---|
| Spacing at full speed | 4 body heights of 75 units (300), every ground family; Audio's per-rock spacings wait for the planet to say which rock |
| Closing as it slows | to 0.55 of that: `base x (0.55 + 0.45 u)`, `u` = speed / 3600 |
| Never closer than | 6 ticks (0.1 s; Audio asked 90 ms). A step skipped for this keeps its number |
| First step | one full spacing after the touch, so a short bump raises nothing |
| Most per slide | 24 |
| Families | rock, soil, sand, mud, ice, paving, from the ground under the body |
| Sound against picture | the step's tick is Audio's crack; the plate drops to rest 5 ticks on (83 ms), the thud |

## What comes up

- **The touch is the biggest burst of the tear** (Accessibility: a player who can't hear sees where the slide began): 14 solid blocks in a fan the way he went, and a wide bank of dust. Size and shape, not brightness. Not on mud or ice.
- **Each step, behind the line:** one thick block of the ground he slid through, broken up at the trench's far edge: the ground's own top colour turned up toward the camera (the lit rock on bare high ground) over a tall broken face of its darker inside. Two tones, no stripes. The torn top rises the way he went in two steps, and there is a gap between blocks so each reads alone. The broken face goes half a block's height into the ground, because the drawn ground can sit low near a moving body.
- **Its colours are the drawn ground's.** Near buildings the game draws city or village paving, so the blocks do too. The rule follows Rendering's switch (`data/render/places.json`, `mask2d`): by column as shipped, or along and across the line in Orb's copy. The buildings are bucketed once a match. As shipped, the ground near the fighting line draws as grey paving almost everywhere on the planet the throw scene uses.
- **Sizes:** 3.6 body heights long and 1.9 tall at the touch, shrinking with the body's speed to a fifth of that where he starts to roll, so nothing is taller than the heap near the stop.
- **Where it stands:** at its own depth, just past the trench's half width (read from `sim/world/trench.gd` when it is on, else the groove the game digs today). A later crater under it takes it down.
- **It stands on the ground as drawn.** In Orb's copy the ground beside the line is drawn about a body height over the game's own numbers, and blocks placed by the numbers were buried. The view reads the drawing pane's tile ground (`vfx_layer.gd` hands it the pane; `skid_view.gd` reads `_tiles.field`, read only). If Rendering would rather not have a private field read, a small function on the pane would replace it.
- **In front of the line:** a flat piece of the top only, no taller than a tenth of its depth (Camera's rule).
- Every third step a loose lump. While it is fast (`u` 0.15 or more, not on mud or ice), a low bow of dust. Reduced motion halves the dust's size, the touch's included.
- A skid on the feet raises nothing, and neither does a roll. A hop off a bump does not start the count again. Nothing is placed ahead of the body.
- Three MultiMeshes, three draw calls, at most 192 pieces.

## Apply

`git apply docs/vfx/pending/skid-slabs/skid-slabs.patch`, **or**, if [rocks-from-ground](../rocks-from-ground/README.md) is applied first (both add to the same lines of vfx_hub.gd), `skid-slabs-after-rocks.patch` instead. Schema, map entry and three cases need Tools' grant.

`render/vfx/tools/skid_check.gd` is its check.

## Open

- Art's "past the heap only flat chips and a crack or two": the cracks are not done.
- Each kind of rock has no shape of its own yet; the planet does not yet say which rock it is.
- On the side that follows the body, the camera moves on fast, so a plate is in view for a short time only.
- Draw cost is not measured. Turf, sand and snow are checked in the rows only, not seen in a match.
