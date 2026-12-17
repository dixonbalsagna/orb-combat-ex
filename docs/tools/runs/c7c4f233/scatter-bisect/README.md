# pileon-scatter-night-2p reads 2.5 on HEAD where sources.json says 1.5: two commits moved it

Bisect for the EP, 2026-12-16. Record only: nothing fixed. The clip, at 960x540, full scale, in Orb's state, Reduce flashing on.

## The answer

| Step | Commit | Owner | What it did to the reading |
| :--- | :--- | :--- | :--- |
| 1 | `f0fe71fb0` (15 Dec): "Pile-On's pack circles calmly ... a felled place refills after half a second" | **Game Design** (data: `data/fight/horde.json`) | 1 to 2; the area reading 1 to 3 (not over 3) |
| 2 | `12252b9af` (15 Dec): "two players in a Pile-On: each half of the split is a calm follower of its own player" (calm-panes) | **Camera** | 2 to 2.5 |

The 2.5 on HEAD is step 2 on top of step 1. HEAD `a9b9c8b84` with `POC_PANES` set false (`render/camera/camera_params.gd`) reads 2, not 2.5; it does not go back to 1 or 1.5, which is step 1.

2.5 is on our gate, not over it, and the clip still passes. The 1.5 in `sources.json` is out of date by two moves.

## Readings

Ticks 1 to 240 (the worst second is at tick 64 to 180 in every one), full scale, then the half-scale primary. PC load while each was read: mean 51 to 70%, never saturated; a read would have been repeated above a mean of 92%. The whole clip on HEAD read the same as its first 240 ticks (2.5 at tick 95).

| Commit | Full scale: primary / area | Half scale primary |
| :--- | :--- | :--- |
| `d21208868` (the clip's first commit) | 1.5 / 1.5 | 2.5 |
| `c3d091b80` | 1 / 1 | 2 |
| `43ebcd05f` | 1 / 1 | 2 |
| `2dab433f0` (parent of step 1) | 1 / 1 | 2 |
| `f0fe71fb0` (step 1) | 2 / 3 | 2 |
| `af5d0cb4a` | 2 / 3 | 2 |
| `97d3a3915` (parent of step 2) | 2 / 3 | 2 |
| `12252b9af` (step 2) | 2.5 / 2.5 | 2 |
| `882589c4c` | 2.5 / 2.5 | 2 |
| `e3e80b84d` | 2.5 / 2.5 | 2 |
| `a9b9c8b84` (HEAD, whole clip) | 2.5 / 2.5 | 2 |
| `a9b9c8b84` with `POC_PANES` false | 2 / 2 | 2 |

## Notes

- The reading also fell from 1.5 to 1 somewhere between `d21208868` and `c3d091b80`. Not chased.
- Step 1 is a data change that slows the pack's circling and refilling, so the fight differs from the first ticks; the flash is not from a change to the picture.
- Method as in `docs/tools/pending/pileon-town-bisect`: each commit exported to the web from a scratch clone in Orb's state, as that commit defines it; read with the flash tools through the capture launcher, one capture at a time, below normal priority, after the PC had been under 60% load for three samples. 55 commits between `d21208868` and HEAD can change a build.
