# A town changing at once: a patch for Rendering to read (2026-12-21)

Performance and Platform, at the EP's request. **Not applied, not run, not even parsed by Godot** (no runs tonight). `git apply --check` passes on 2b2a93816. Rendering owns the files and the decision. The ranking behind it is in `docs/perf/hitch-causes-2026-12-21.md`.

## The problem

Every building in view that a blow has changed (down, floors, hit points) is redrawn on the same frame: its parts, its windows' texels, its footing, and its people start running. Ground-only changes are already held to 24 a frame (`VIEW_MOVED_N`); changes from a blow have no limit. The long frame was last measured on 3 December (web, older code): 56 to 65 ms with 14 to 18 falls.

## The fix

At most `VIEW_CHANGED_N` (12) changed buildings are set a frame, or a quarter of those waiting if that is more. Longest waiting first, then nearest the camera along the line. **Never held back:** one with a body within half its width plus 300 units, one whose floors opened, a roof send's fall, one whose top is still coming down, one not yet drawn once. A held building keeps where it was hit, so its damage still spreads from that side. `PlanetView.changed_n = 0` turns it off.

## What the player sees during the wait

Buildings nearest the camera break on the blast's own frame and farther ones over the next few, moving outward. Each changes once, from as it stood to as it is: nothing fades, quivers or takes a second shape, and no fall's clock is moved.

| Buildings changed in view at once | All drawn changed by |
| --: | :-- |
| up to 12 | the blast's frame, as today |
| 30 | 2 frames later |
| 50 | 4 frames later (67 ms at 60) |
| 100 | 6 frames later |

**I have not looked at it on screen.** It changes what is seen, so it needs the side-by-side and both flash modes.

## What it is worth

Unmeasured. A guess of 0.1 to 0.3 ms a building puts 5 to 15 ms of a 50-building frame onto the following frames. It moves work; it removes none.

## Risks to judge

- Dust, glass and sound stay on time, so a far building's can start a few frames before the building changes. A window blow-out writes its windows directly and could show on a building not yet changed.
- A body crossing more than 300 units in those frames could meet a building still drawn standing.
- A second pane follows the first pane's order, by the first camera.
- The window textures are uploaded whole on each of those frames instead of once. If that upload is dear, it eats part of the gain: the bench must read it.
- Its people start running when their building is drawn, so up to a few frames later.

## Before landing it

1. `sweep_check.gd`, `stage_check.gd`, `shape_check.gd`. The patch puts `changed_n = 0` in all three, so they test what they tested before and **no check covers the new path.** A row for it is Rendering's to add (all changed buildings set within the frames above; a building by a body set at once).
2. The side-by-side and the flash checks on a town blast.
3. Timing in the quiet hour, off against on.
