# Planet Toy

A prototype of the planet tool Orb asked for on 19 December 2026: a seeded random planet with settings, for the campaign and versus. Kept outside the game like the ground and view previews. Made with AI assistance (Claude). The design it follows is `docs/ep/proposals/planet-tool-design.md`.

**Open `index.html` by double-click.** Nothing to install, nothing from the internet, and it keeps nothing when it is closed. It is for the team and Orb's friends by file; it is not for a public page.

It is for judging the settings: which are worth having, what their steps should be, how many is too many. World ports the ones that survive.

**Its planets are not the game's.** The toy makes them with a small generator of its own, shaped like the game's. The same seed is a different planet in the game, and the page says so at the top. The Executive Producer's call for Orb's first try (19 December 2026): Research's plate code is not built in.

## What it does

- **One press makes a planet.** "Roll a planet" takes a new seed. Every setting starts on "Roll", so each seed is a different kind of world.
- **Twenty-five settings,** and one switch for a great landmark. Seven are up front (land and sea, the number of continents, their shape, mountains or plains, temperature, cities, megacities); the rest are behind "More settings", in six groups. Each is a row of named steps. Pick a step to hold it; held steps stay put when you roll again.
- **A globe you drag to turn,** or a flat map. The globe is seen from outside: with north up, east is to the right, and a drag carries the land with it. Megacities, cities, towns, landmarks and peaks are marked on it.
- **What you got, in plain lines** under the globe: land and sea, continents, mountains, ice, the commonest climates, the places and roads. Where the planet could not give what was asked, a line says so in yellow.
- **A strip of the land side-on:** click any place to see the ground along a line through it, with its skyline.
- **A planet code** you can copy, and a box to paste one into. The same code makes the same planet.
- **Six ready-made mixes:** Standard, Archipelago, Desert world, Ice world, Megacity, Wilderness. Standard puts every setting on its everyday step, called Normal where it has a middle; the others set a few steps and leave the rest rolled.

## What to try

1. Press "Roll a planet" a few times.
2. Hold a number of continents and a shape, say "Two" and "Long and winding". Roll again: both stay and everything else changes.
3. Press "More settings", open "Mountains" and try each choice under "Where mountains rise" with "Mountains or plains" on "Many". Look for where a range stands right at the sea, and where it runs well inland.
4. Press "Desert world", then "Ice world", then "Megacity".
5. Ask for 24 cities and 4 megacities on a "Mostly sea" planet and read the yellow lines.
6. Click a megacity on the globe and look at the strip under it. Change "City variety".
7. Say which settings you would cut, which steps are missing, and whether twenty-five is too many.

## The settings

### The planet

| Setting | Steps (the everyday one in bold) | In the game today |
| :--- | :--- | :--- |
| Planet size | Tiny, Small, **Medium**, Big, Huge | Built in the game |
| Land and sea | Mostly land, More land, **Normal**, More sea, Mostly sea | Built in the game |
| Number of continents | One, Two, **Three to five**, Six or more, Many islands | New generator work |
| Continent shape | **Realistic**, Long and winding, Ring around a sea, Shattered | New generator work |

### Mountains

| Setting | Steps (the everyday one in bold) | In the game today |
| :--- | :--- | :--- |
| Where mountains rise | **Where plates meet**, East coasts, West coasts, Every coast, Down the middle, Scattered | New generator work |
| Mountains or plains | Flat, Few, **Normal**, Many, Mountainous | A new dial over numbers the game has |
| How tall and rugged | Rolling, **Normal**, Towering | A new dial over numbers the game has |
| Volcanoes and island chains | None, **Some**, Many | A new dial over numbers the game has |

### Climate

| Setting | Steps (the everyday one in bold) | In the game today |
| :--- | :--- | :--- |
| Temperature | Cold, Cool, **Normal**, Warm, Hot | Built in the game |
| Polar ice | None, Small, **Normal**, Large, Ice age | A new dial over numbers the game has |
| Ice caps | **North and south**, North only, South only, Neither | New generator work |
| Rain | Very dry, Dry, **Normal**, Wet, Very wet | A new dial over numbers the game has |
| Forest | Bare, Thin, **Normal**, Thick | A new dial over numbers the game has |
| Climate pattern | **Hot middle, cold poles**, Patchy, Same everywhere | New generator work |

### Rivers and lakes

| Setting | Steps (the everyday one in bold) | In the game today |
| :--- | :--- | :--- |
| Rivers | None, Few, **Some**, Many | Written in the game, switched off |
| Lakes | None, Few, **Normal**, Many | Built in the game |

### Cities and towns

| Setting | Steps (the everyday one in bold) | In the game today |
| :--- | :--- | :--- |
| Number of cities | A number, from 0 to twice the size's own (**12** on a medium planet) | Built in the game |
| Number of megacities | A number, 0 to 4 (**1**) | New generator work |
| Towns | None, Few, **Normal**, Many | Built in the game |
| Where places are built | **Anywhere good**, Coasts, Rivers, Plains, Mountain passes, Evenly spread | A new dial over numbers the game has |
| City sprawl | Tight, **Normal**, Sprawling | A new dial over numbers the game has |
| City variety | Alike, **Normal**, All different | New generator work |
| Roads | None, **Main roads**, A road web | New generator work |

### Landmarks and wear

| Setting | Steps (the everyday one in bold) | In the game today |
| :--- | :--- | :--- |
| Landmarks | Rare, **Some**, Many | New generator work |
| One great landmark | **Off**, On | New generator work |
| How worn the world is | **Untouched**, Weathered, Old battlefield | A new dial over numbers the game has |

A rolled setting lands on its everyday step 40% of the time and on any step otherwise, so most rolled planets are strange in a few ways and ordinary in the rest. Planet size is never rolled: it stays on medium until it is chosen.

## The second sitting: Orb's notes of 20 December 2026

Orb tried the toy and wrote (`docs/ep/reviews/orb-planet-toy-2026-12-20.md`): "pass these along and lets get this planet generator looking great", and of the mountains, "Push this scope of environmental variety into the tuning." Four things changed, and the look with them.

1. **The number of continents and their shape are two settings side by side, and neither does the other's job.** "Number of continents" is One, Two, Three to five, Six or more, or Many islands, and it is now what the planet has: each continent is laid round a middle of its own, and the sea is kept between them. "Continent shape" is what each one is like: Realistic, Long and winding, Ring around a sea, or Shattered. "One great continent" and "Twin continents" were numbers posing as shapes and are gone, as is "Many islands" as a shape. A planet that cannot give the number asked says so, except a shattered one, which is in pieces by its nature.
2. **"Where plates meet" no longer draws straight bands that meet in a Y.** Each continent drifts its own way, and its leading coast is pushed up into a range near the sea. Inland, ranges rise where two plates close on each other: they bend with the plates' edges, fade and break along their length, stand to one side of the join, and where three plates meet the weakest arm stops short. Plates are kept apart so no two edges run side by side. The ideas are Research's, from its study of plates (`docs/research/planet-gen.md`); the code is the toy's own.
3. **A range is not the same all the way along.** Its distance from the sea wanders from nothing (sea cliffs) to well inland, its width changes, and it has gaps. This holds for East coasts, West coasts, Every coast and Where plates meet. Where mountains stand at the sea they are drawn as dark cliffs, and a line under the globe says how much of the coast they hold. When more mountains are asked for than the rule gives, the ranges widen into foothills; they no longer scatter into a web of thin lines.
4. **The globe was mirrored.** East was drawn on the left, so "East coasts" put its ranges on the left. It is now seen from outside, as a globe is.

**The look.** The map is drawn at four times the size with its stair-steps cut, so coasts, rivers and roads read as lines and not as blocks; nothing is blended, and every colour is still one of the planet's flat tones. Ranges have crests and saddles and are lit harder than hills. Lakes have a plain bending shore. The climate's belts wave, so no line of desert or forest runs straight round the planet.

**Planet codes from before 20 December mean other planets now,** because the steps of two settings changed.

## The third sitting: Orb on ice, 20 December 2026

Asked whether the ice cap counts as a continent, Orb wrote (`docs/ep/reviews/orb-planet-toy-ice-2026-12-20.md`): "the ice cap doesn't count as a continent. can the generator include options for "north or south" or "north and south" or "neither", with sea ice where there is no ice cap"

1. **Ice is never a continent.** A land is counted by the ground that shows. A land wholly under the ice is neither a continent nor an island, and the share each land holds is its share of the ground that shows. "Two" means two continents you can see, whatever the ice does.
2. **"Ice caps" is a new setting, under Climate, next to "Polar ice":** North and south, North only, South only, or Neither. "Polar ice" is still how far the ice reaches (None, Small, Normal, Large, Ice age; two of its steps lost the word "caps", since the ice is not always a cap now).
3. **An ice cap is one sheet of ice** over land and sea alike, drawn as one flat white. Nothing is built on it and no road crosses it. The sea is frozen a little way past its edge.
4. **A pole with no cap has sea ice.** Its land keeps its own cold ground, tundra and snow peaks, and its sea freezes: solid well inside, broken into floes with open water at its edge. Sea ice is sea, not ground: it is a thin slab on the water in the side view.
5. **The line under the globe says which:** "an ice cap at each pole", "an ice cap in the north, sea ice in the south", and so on.

**Older planet codes still work.** The new setting rolls after all the older ones, so a seed keeps every other roll it had, and a code from before today is read with its ice caps rolled. The poles of an older planet may look different now.

**The sea between two continents is no longer a canal.** Where two continents faced each other, both coasts used to run along one smooth line a place or two from the middle of the sea the toy keeps between them, ruler-straight and side by side (seen on seed 42). On realistic and shattered land the line between two continents now wanders, the sea there is wider, and each coast takes its own shape from the land behind it. Long and winding land and rings are as they were: they keep their own shape and had no such coasts. Planets with two continents or more have other coasts than before where continents face each other; the number of continents is kept as often as it was.

**What is whose.** The choice of poles and the sea ice are invented for the toy. The game has an ice cap in the south today, which World says is land of its own; what the game's generator could honour of this is World's to say.

## What is the game's and what is made up

- **The game's:** the five planet sizes with their city and town counts and lap times (World's table), and the names and steps of the three dials World has built (land and sea, temperature, cities).
- **Shaped like the game's, but the toy's own:** the generator. It has plates, ranges, a climate from latitude with rain carried by the wind and dropped on rising ground, rivers that run downhill, and places scored by the ground they stand on, as World's generator does. It is not World's code, and no planet here is a planet the game would make from the same seed.
- **Invented for the toy:** the five numbers of continents and their four shapes, the six rules for where ranges form, megacities, roads between places, the great landmark, old craters, and every number behind them.
- **Guaranteed by the toy, and worth keeping in the game:** the share of land and the share of mountains are what the step asks for, on every seed. No place, built-up ground or road is ever put in the sea, in a lake, in a river or on the ice. A place that cannot be placed is reported, not squeezed in.
- **Not the game:** the map is coarse (512 by 256 places for the whole planet), the strip is not to scale, and there is no fight.

## What the settings would cost the game

World read every setting on 19 December 2026, and on 20 December the three things the second sitting added: a kept number of continents, the new plate ranges, and coast ranges that wander. None is one the game's generator could never honour. The three new ones it could honour as targets tuned over many seeds, not as a promise on every seed; World's guess is half a second to a second more on a start of about 7 seconds, to be measured, and World would land each as a setting whose everyday step is today's planet. These have a cost:

- **Number of continents:** Can be kept in the game, but replaces its continents; the south ice cap counts as extra land.
- **Where plates meet:** The game has plate ranges; bent belts are a modest addition.
- **Coast ranges and cliffs:** Needs a coast-distance map made with the planet; shares are tuned, not exact per seed.
- **How tall and rugged:** Towering with Mountainous leaves fewer places than asked: the ring the fight flies has a limit on slope, and steep ground holds no city.
- **Number of cities:** Buildings are most of the work at the start of a match: about 3,000 on a medium planet, a start of 7 to 9 seconds. Twenty-four cities add to that. Not measured.
- **Number of megacities:** Four megacities could double or triple the buildings, and so the wait at the start. Not measured.
- **One great landmark:** On the line a fight flies, a building is a box one lane deep. A truly huge landmark is scenery off that line, or new work on what fighters can hit.
- **How worn the world is:** An old battlefield is thousands of craters made before the match. They need a cap.

World is also parking a fix that keeps buildings off ice and mountains in the game, so the toy's rule holds there too. Rivers are written in the game and switched off; an earlier copy of this page called them built.

## Rough edges and open questions

- **A cliff coast holds no harbour city** in the game (World). The toy does not know this yet, and a Many-islands planet may leave the game no land on the line a fight flies.
- **Twenty-five may be too many.** Seven are up front and the rest behind "More settings". Which seven is Orb's to say.
- **Holding a setting is done by picking a step,** and "Roll" lets it go. The design had a separate pin; this is simpler and I think it reads better.
- **A megacity** is three times a city's reach and nothing more here. What it is in the game, in districts and towers, is World's and Art's to say.
- **Roads are drawn where a route over land exists.** A place on another continent gets none, and the toy says how many are left out. Ports and bridges would be the game's answer.
- **The strip's buildings are marks, not a skyline.** "City variety" changes how alike they are from city to city; it is a hint at the setting, not a look target.
- **Seen in headless Chrome only.** Not tried: Firefox, Safari, a touch screen, a controller.

## Files

| Path | What |
| :--- | :--- |
| `index.html` | The whole toy: the settings, the generator, the drawing and the page, in one file |
| `check.mjs` | Checks the toy with no browser |
| `stills/` | Pictures of the page, taken in headless Chrome through the team's guarded launcher |

    node prototype/planet-toy/check.mjs

Run it after any change to the toy. It fails if this page stops naming a setting or a step the toy has.

## Checked

- `check.mjs`: 703 rows pass, on 226 planets.
- What the rows hold: land is the share of the planet each "Land and sea" step asks for; mountains are the share of the land each "Mountains or plains" step asks for; "None" for polar ice, rivers, lakes, towns and roads means none; a cold planet has more cold land than a hot one, an arid one more desert, thick forest more trees; one, two, three to five and six or more continents are what the planet has, for realistic, winding and ring-shaped land, and many islands are many; winding land has more coast, a ring holds a sea, shattered land is cut and holds together; a planet that falls short of the number says so; volcano islands never join two continents; a range stands partly at the sea, partly between and partly well inland; on the globe east is to the right and a drag carries the land; the larger map has only the planet's own colours; ranges on east sides, west sides, along coasts and down the middle stand where they are asked; no ground open to building is water, ice, a peak or a river; no built-up ground or road lies in water or on ice; a planet that cannot hold what was asked says so; a held step never moves and a rolled one does; a planet code reads back as itself.
- 45 deliberate breaks of the toy were each caught by a failing row (a city allowed in a lake, a road over a lake and the ice, falling short in silence, a held step that moves, a mirrored globe, volcano islands joining two continents, a range at one fixed distance from the sea, and the rest).
- The ice: a cap stands only at the poles asked for, and is ice over land and sea alike; a pole with no cap has no ice cap at all, keeps its land, and has sea ice that is solid inside and broken at its edge; no ice at all when polar ice is None; ice is never counted as a continent or an island; every older setting rolls as it did before the new one came; an older planet code is still read.
- The sea between two continents: at its narrowest tenth it is at least seven places wide, and the coasts that face each other across it are not straight lines.
- Seen in headless Chrome only, at 1400 by 1000.
