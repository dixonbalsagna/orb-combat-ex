# The camera turning in a city: keep-off and the sight line (2026-12-21)

Performance and Platform, at the EP's request. **Not applied, not run, not parsed by Godot, not looked at on screen.** `git apply --check` passes, alone and with my three other patches. Rendering owns the files and the decision.

On a swing frame the tile ground costs about 6 ms: keep-off 2.7 to 2.9 and the sight line 1.4 ([city-view-profile](../../../rendering/city-view-profile-2026-12-21.md), measured headless). This patch takes **a small part of that: about 0.5 ms (a guess)**. It is small because the rest is cold reads of the sim's ground and the store, which the picture can't make cheaper without drawing something else.

## `turn-ground.patch`

| Change | What it saves | What a player sees |
| :-- | :-- | :-- |
| Keep-off reads 6 columns a swing frame, not 12, and starts over from the fighters every 16 frames, not 8. The reach is the same (96 columns) | 6 cold ground reads and 6 bowl reads a swing frame: about 0.3 to 0.6 ms (guess) | Fighters and the pack: the same, read every frame. Dust, effects and fallen bodies on the ground within that reach may hold their height for up to a quarter second during a turn, where it is an eighth today. All read again once the turn stops |
| The sight line's lower rows are built from the row before | about 0.2 ms each time the line is read on a turn (guess); out of a turn too | Nothing: the same numbers (checked in a Python copy, 20,000 random lines, no difference) |

No ground vertex reads the keep-off table, so the ground itself cannot quiver from this. The line is still read every frame of a swing.

## Left out

**Taking a turning column's height from the tiles** would remove nearly all its reads. I wrote it and dropped it: the tiles' ground differs from the sim's most where they are coarse, so dust and fallen bodies would sit at the wrong height through the turn and step when it stopped.

**Skipping bodies off the screen** needs every pane's view inside `keep_off`, and nobody has counted how many of the pack are off screen.

## What would take more

- The bodies' own ground (two column reads each, every frame) and the sight line's 64 store reads. A batched column read, as `WorldStore.bowlsAtBatch` is for bowls, would give the same bytes faster. That is sim code (World's or Simulation's).
- Nobody has timed keep-off's bodies against its columns. My 0.3 to 0.6 ms rests on the columns being about a third of it.

## Checks

- `feet_check` and `crater_still_check` (its swing row is the quiver check), with their negative controls.
- Bench: the chase's city turn (`prepare.mjs --city`, `turn-read.mjs`, timers `g_keepoff` and `g_profile`). The crater baseline has no swing frames, so it can't judge this one.
