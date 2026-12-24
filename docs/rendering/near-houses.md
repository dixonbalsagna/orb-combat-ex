# The buildings between the lens and the fight

Rendering, 2026-12-23. How a building in front of the fight goes with the ground it stands on. Its switch is `nearHouses` in `data/render/see-through.json`, off on main; trial row `near_houses`, which needs `see_through`. Without see-through the band brings near buildings down and none of this runs. How a view that moves fast calms the town is a switch of its own: `fast-view-calm.md`.

## What went wrong

The near ground's rule (`tile_fore`, `fore-relief.md`) keeps the land between the lens and the fight at or under the line of sight, so no hill hides the fighters. The ground and its water follow it. The buildings didn't. With see-through on, every building stands at the height the match gives it, so a house on a hill the rule had taken away hung in the sky.

The EP found it in a clip of a tier 4 throw on planet 7: a house 337 high, 1,039 in front of the fight with the lens at 1,552. The rule held its hill down by 339, and its foot was 336 over the ground drawn.

## The rule now

`PlanetView.fore_houses`, once a frame for each pane, before the see-through shares are written. The numbers are in `RenderLook` (`HOUSE_*`).

| The ground under it is held down by | The building |
| :--- | :--- |
| under a pixel | stands as it is |
| up to 180 units, or 0.55 of its own height if that is more | comes down with its ground and stands on it |
| more than that | goes with its hill, at once. No fade |

So a house goes when its hill does, and a tower stays: most of it is still in the picture, and it stands lower.

**It can't blink.** One that is gone comes back only when its ground is held down by less than 120 (0.35 of its height), and either way it then stays as it is for a second. One that isn't in the picture yet is settled before it comes in. The older rule that leaves out a building within 300 of the lens has a margin now too: it comes back once it is 1,000 from the lens.

**One a fighter can touch never goes.** A fighter touches what reaches the line he fights on, and there the rule holds nothing down. A building goes only when all of it is at least 192 in front of that line, and it comes back at 128. One near any body, off the line too, stays: within 140 of where he is or will be in half a second.

**A trench on the line** opens the near ground further. No building comes down for that; its foot reaches down instead.

**A very wide view** (the lens past 5,000) looks at a building's middle only, at up to 300 of them a frame, and leaves out what is under two pixels.

## How it is drawn

`building.gdshader` has a list of 128 places, each with how far a building comes down and the lowest its foot reaches. A building's place is in its `stub_tex` value, beside its see-through share, so all its parts move as one, and its windows stay where they were on the wall. A place past the end of the list means gone. When more than 128 are held down, which only happens in the widest views, those on the line, those that have a place and those whose foot goes down the most come first, and the rest go with their ground.

## The check

`render/tools/house_foot_check.gd` reads what the shader is given and the ground each pane really draws.

- **By default:** the clip's throw, every tick, and then 12 places round the planet. It fails when a building's foot is more than 12 units, and two pixels, over ground held down for the view.
- `--fight=60`: two computer players then fight for a minute at each place. It fails when one leaves with its hill or comes back in the picture within a second of its last time, or a fighter comes within 120 of one that is gone.
- `--no-drop`: the buildings stay at the match's height, as before. It must fail.
- `--no-margin`: they leave and come back at one distance.
- `--one`: one view, no split.
- `--no-key`: with `nearHouses` off. It must fail too.

## Left alone

- A match with depth on (`S.depthOn`) isn't covered: the lobbies use the same texture there, and the game plays with depth off.
- A house on a cliff edge can overhang at one corner. World's footings go at most 320 under a building's base (`TILE_FOOT_CAP`). It is older than this, and noted for after the 26th.
