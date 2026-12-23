# The body ploughs

Orb, 2026-12-22: the trench of a sliding body must break open in front of the body, not behind it. Game Design's page is [ground-that-breaks.md](../design/ground-that-breaks.md), section 1.9. This is how the picture does it.

Switch: `enabled` in `data/render/plough.json` (off). It needs World's trench (`data/biomes/trench.json`). The page words `plough` and `noplough` turn it on and off for one run.

## What you see

- **The ground breaks half a body height past his front**, a body height ahead of his middle. It breaks at the trench's whole width at once, with a ragged edge.
- **He lies in it.** From that edge to his back the ground is 0.3 of a body height down, or as deep as the trench is there if that's less.
- **Behind him it drops** to the depth the match's trench will have. A fast body has a drop right behind it (0.4 of a body height long). A slow one has a longer slope (0.8).
- **At the end the edge closes on him.** Over the last three body heights the edge draws back evenly to his front while the floor comes up to level, so no hole is left past him when he stops. It does the same before a hop longer than a body height.
- **A short hop is ploughed through.** In a longer one the ground is shut behind the take-off within six ticks.
- **Through a crater** he lies only as deep as World's trench is there, evenly up to it and from it.
- A body that's caught, or a slide the network takes back, leaves nothing drawn that the match hasn't cut (six ticks to ease).

## How it works

It's a picture only. The match, the body's place in it and World's trench don't change, and nothing in the match can read the ground ahead as open.

World cuts its trench three body heights behind the body, a piece at a time, so the ground under him never changes in the match. `RenderPlough` (`render/core/plough.gd`) works out, once a tick, the pieces World is going to cut from there up to the body: the thrown body's pieces, the slope at the end, the open scoop at the touch and the skid's own cut, with World's own formulas and data. `RenderTileField.plough_on` lays that shape over the ground tiles each frame, up to the body's drawn place, and `plough_off` puts the tiles back as they were before the next frame's work. So nothing is left behind, and World's real piece arrives in ground that already looks like it.

- **Where he stops, and where he leaves the ground,** is worked out ahead with World's own braking, step by step over the ground as it lies, its grip read at each place. World's `journey` gives the same but takes about 3 ms a call. Over the last three body heights it's within 3 units of `journey` in every throw of the check.
- **The body** lies on whatever ground is drawn, as it always has (`RenderTileGround.body_lift`), so his feet are in it with no gap.
- **What stands in the way** goes in the frame the open edge reaches it, not sooner.
- **How steep** the drop can be is limited by the tiles: their points are 32 units apart.

## If it takes too long

Two numbers in the data, both off:

1. `redraw` 12 (it's 0): drop this first. The shape stands until he has slid 12 units, so for a slow body it's worked out about every other frame, and the edge moves in small steps. A fast body goes further than that in a frame, so it saves nothing there. It takes a third off the average on most throws and nothing off the worst frame.
2. `level` 4 (it's 3): the shape is worked out only for the finest tiles. A view from far off then shows the ground whole until the match's trench is there; up close nothing changes. It takes a sixth off the average and a fifth to a third off the worst frame.

The check passes with either.

## For VFX

`PaneWorld.plough_edge(host, i, a)`: where the ground breaks in front of body `i` as it's drawn. It gives `x` (that edge), `z`, `dir`, `half` (half the trench's width), `deep` (how deep the match's trench will be at that place), `run` (how far he has come since the touch) and `left` (how far he still goes), or an empty dictionary when he isn't ploughing. `x` closes on him over the last three body heights as the edge does, and stands at his front, half a body height from his middle, when he stops.

## Known limits

- When he hops further than a body height, World ends the trench with its even slope in that tick, so the ground one to three body heights behind him comes up in one frame (by up to 33 units at tier 4).
- A skid that turns to a tumble straight after a hop never gets the skid's own trench, and nobody can tell before it happens. One place was 14 units too deep there, for a few frames.
- Seen along the ground, as on open sand, the front edge looks narrower than it is: it's as wide as the trench.

## The check

`render/tools/plough_check.gd` reads the mesh the game really draws, on every frame of a throw. Its head says what each row looks at. `--off`, `--late` and `--deep` must fail. Where World's trench is off in the data, it checks that nothing is drawn open and the match is the same.

It takes a match back with the network's snapshot, so it stays out of the packaged game (`exclude_filter` in `export_presets.cfg`).
