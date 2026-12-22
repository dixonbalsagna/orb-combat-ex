# Craters on the small map (design, 2026-12-21; nothing built)

UI & UX, on the EP's brief. The red line is never to be lost, and the map is 154 to 216 px across.

![The map at its true size, after three laps](img/planet-map-craters/true-size.png)

![Closer](img/planet-map-craters/close.png)

*Mock-ups: the line, marks and colours are the small map's; the planet is the planet toy's; the craters and the flight are made up.*

## Which craters show, and as what

**Every crater on land leaves scorched ground; only great ones get a ring.**

1. **Scorched ground:** each crater darkens its own patch (its radius plus about 2 px, never under 3 px across the radius). All of them are **one flat tint**, so ground hit fifty times is no darker than ground hit once. A fight site reads as one patch, shaped by where the blows really fell.
2. **A ring:** a crater 9 px across or more (8 on the smaller map) also gets a dark floor and a thin pale rim. That is a big special or a meteor, the ones a player remembers.
3. **Nothing on water.** A crater in the sea floor is under water, and drawn there it looks like a hole in the sea.
4. **Under the red line, always:** land, scorch, rings, cities, the flight ring, the lines, the marks.

## Why not a ring per crater

- **All of them:** hundreds of 1 to 5 px rings, grit that hides the land.
- **Only 4 px and up:** fights happen along the flight, so **the red line covers most ordinary craters.** The patch is wider than the line, so it shows either side.

## With two players

The white line under the red (planet-map-two-lines.md) covers more ground, and the patches still show round it at both sizes.

## How it would be built

- Read the sim's own crater records (`S.store`: position and radius), never write them. Skip a record another has replaced.
- **Paint into a second picture on the globe's faces, a crater at a time as each is made,** and let the globe's shader turn it with the land. The cost is per new crater, not per frame, however long the fight. The few great rings are drawn with the line.
- Appears on the next redraw, in one step. No fade, glow or pulse.
- The match-over card's two large globes show the same: the fight's damage with the flight drawn across it.

## Open

| Question | Whose |
| :--- | :--- |
| Is scorched ground what you want to see, or only the great craters? | Orb, on the stills |
| The tint against forest and sea coast, and the red line over it in colour-blind presets | Accessibility |
| Beam trenches as dark strokes, fallen cities as open rings | Later, if this is liked |
| Real counts and sizes from a long fight (the stills' are made up) | UI, from the measuring run |
