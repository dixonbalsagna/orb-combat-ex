# The calm in a view that moves fast

Rendering, 2026-12-23. With Reduce flashing on, what a fast view passes is drawn with less contrast for as long as it moves. Switch `calmTown` in `data/render/see-through.json`, off on main; trial row `calm_town`. It needs neither see-through nor `nearHouses`, and no change to the camera.

## Why

Two players fly apart, or one is thrown, and the view goes after them at 10 to 140 pixels a tick. Pale towers, dark ones, lit windows, trees and tall grass slide over the same places, and those turn bright and dark several times in a second. No single thing flashes: it's the picture going by.

## The look decides

- **Nothing in the town or the plants is ever brighter than in a still picture.** What is bright comes down, what is dark stays (`calm_near` in `skycol.gdshaderinc`). Bringing both sides toward gray gave bright blue roofs and a haze over the whole town, and was dropped.
- **Far rows change less than near ones.** It's the near ones that swing.
- **A night stays a night.** Near walls go toward the ground's tone, down, not toward gray.
- Hue is kept. Nothing is blurred, faded or taken out.
- A still or slow view has none of it.

## When

`PaneWorld._town_run`, once a frame for each half. The numbers are in `RenderLook` (`CALM_FAST` to `CALM_TALL`).

**How fast is measured in the picture:** how many pixels a place moves a tick, at a height of 720. So flying, climbing and zooming all count, and the picture's size doesn't. It's asked at two depths, behind the fighters' line and in front of it, because what is near passes much faster.

| | None of it up to | All of it from |
| :--- | ---: | ---: |
| Behind the fighters' line | 11 pixels a tick | 21 |
| In front of it | 19 | 36 |

**It comes in 0.15 seconds in a very fast view and in up to 0.4 in one that is only just fast, holds for two seconds after the view was last fast, and goes in 1.2.** The hold is for a player who darts, stops and darts: with one second the town grew light and dark with every dart, with two it stays in one calm. A start is finished even when the dart is over, so a short dart doesn't leave it half done. All of it counts the match's ticks and never the clock, so a replay or a film shows the same.

**A thrown fighter's view begins with the blow,** as soon as he is sent hard enough for the camera to follow him. The view leaves at 40 pixels a tick or more within a few ticks. He hangs in the blow for about ten ticks first, and the calm uses those. One who is thrown by a beam doesn't hang: there the pale ground is down in the tick he moves, as it is without this change, and the dark ground comes up after it.

**A blow in a view that is calm already changes nothing in one tick.** Until 2026-12-24 it did: the ground went from the fast view's rule to the throw's in the tick somebody was sent, and with it from dark to light over most of the picture. In a pile-on in a night town that was at every hard hit. Now each view keeps the rule its calm began with.

| The calm began | The ground when somebody is sent | Afterwards |
| :--- | :--- | :--- |
| with a fast view | keeps the view's rule: it only comes down, and by no more than a fifteenth of the way a tick | the same |
| with the throw, in a still or slow view | what is pale comes down as fast as he leaves; then what is dark comes up, over 15 ticks | over to the view's rule in 45 ticks, once he slows |

**In a split** a second half begins with the first one's calm, whose picture was the whole screen's until then. As the split closes, its calm becomes the first one's again, so the town has one tone when they join.

## What

| Part | At full calm |
| :--- | :--- |
| Lit window | at most 0.04 over its wall in luminance by day, 0.08 at night (a warm window is what makes a night town); its own colour |
| Wall far off | at most 0.07 over the sky's tone, and never down by more than 0.1 |
| Wall near the camera | at most 0.07 over three quarters of the ground's middle tone, and never down by more than 0.3. What it loses in light it gains in colour, so cream, ochre and gray houses stay three kinds |
| Trees, bushes, rocks, grass | at most 0.045 over the ground's tone low down; high up, over the tone midway from there to the sky |
| Ground | 0.8 of the way to 0.76 of the middle tone, half its own kind's and half the whole stretch's, and only down. From a still view, under a throw: toward the stretch's middle tone, up or down, as without this change |

**One tone a building,** by the depth of its middle. By each point's own depth, a roof in between went from dark to light across itself.

**Nearer, not flattened:** what was brighter still is, so a wall keeps its panes and a tree its facets. A see-through model's edge lines stay dark.

**Only the ground under a throw from a still view can come up,** where it's darker than the middle tone: a groove's dark side and its pale one have to meet there. That is the calm a throw has had since before this one. It came up in one tick then, and takes 15 now.

With Reduce flashing off, or the switch off, the picture is the same to the pixel as before.

## The check

`render/tools/town_calm_check.gd`, through the game's own main: a tier 4 throw on planet 7, every tick, the view's travel measured from the camera. It passes when two thirds of the calm is there in the first fast tick of each half and all of it from the fourth, it never rises by more than 0.13 a tick or goes by more than 0.02, it is gone at the end, and there is none without the setting or the key. `--late` makes it wait for the view to move: it must fail.

It also follows the tones, tick by tick, through that throw, four throws sent into a view that is fast already and 25 seconds of a pile-on in a town at night. In the first 20 ticks after somebody is sent into a view that is already fast, the ground may get brighter by 0.01 a tick (relative luminance before the world's light). Anywhere else nothing may get brighter by more than 0.03 a tick or darker by more than 0.06. Pale ground under a throw from a still view is said and not judged. `--jump` puts the old step back: it must fail. The check works the tones out from what the shaders are given, by a copy of their formulas, so a changed formula has to be changed there too.

`open_check` has a line for what the shaders are sent. What the shaders do with it shows only in a picture.

## Not covered

- Pieces flung by a blow, energy, and the fighters. They are VFX's, and have a setting of their own (`rubble_calm`).
- The far blocks on the horizon (`far_town.gdshader`): they have no lit windows and hardly move.
- Reduce flashing off: nothing here changes it.
