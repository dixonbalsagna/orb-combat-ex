# The planet tool: a seeded planet with settings

Orb's stand-in, 19 December 2026, for the EP, World, Research and UI. **A proposal: nothing here is built, ruled or approved.** Made with AI assistance. Read, not run: Orb's playtest of 19 December, the vision page, World's planet pages (`docs/world/planet-dials.md`, `planet-gen2.md`, `plates-b.md`, `rivers.md`, `planet-sizes.md`, `planet-overhaul.md`, `road-paint.md`) and the generator's data files in `data/biomes/`. I did not read the generator's code, so "today" below is what its data and its own pages say. World has since written its own read (`docs/world/gen-today.md`); where the two differed I've taken World's.

## What Orb asked for

> I want a big time pass on the world generation, a player should have some granular control over world generation. Collaborate with my stand-in to create a planet generation tool for the campaign and/or versus. Players should be able to quickly create a randomized planet with a seed, and additional options and toggles to fine tune for their liking. Please try to think of around 15 individual settings but don't strictly limit, include things like: where mountain ranges form (continents' east sides, continents' west sides, random); overall continent shape (realistic, snakey, super archipelagos, [...insert more here...], random); ratio of mountains to flat land; number of cities; number of megacities;

And earlier, recorded in the vision page: "ideally each planet should have a megacity, several large cities, townships, points of interest.... player customization should be allowed so a player might want more cities crammed together on a small planet, or another player might want to have a large desert world with barely any water and no cold climates. Lots of customization for versus mode and custom games, a more tailored but still random planet for the campaign."

## The short version

1. **One press makes a planet.** A seed and a Roll button. Every setting below starts on "Random", so a player who touches nothing still gets a different, whole planet each time.
2. **Twenty-four settings in six groups,** each a short row of named steps, never a free slider. Picking a step holds that setting while the rest are rolled again.
3. **Nothing is refused.** A desert world with twelve cities is the player's to ask for. Where the planet can't give it (no room, no land), it gives what it can and says so in plain words under the globe.
4. **Seven of the twenty-four are already built** (one of them, rivers, is parked and switched off). Nine are new dials over numbers the generator already has. Eight need new generator work, and three of those are ones Orb named: continent shape, where ranges form, and megacities.
5. **The same seed and settings make the same planet on every PC,** so a replay, a second PC and a friend typing in a planet code all get it.
6. **It is built as a toy first,** like the ground and view previews: seed in, settings, a globe out. Orb tries it, then World ports the settings that survive.

## The settings

**Changed after Orb's notes of 20 December 2026** (`docs/ep/reviews/orb-planet-toy-2026-12-20.md`; the toy's README has the detail). The tables below are as first written, and the toy now differs from them in three places:

- **Number of continents** is a count the planet keeps (one, two, three to five, six or more, many islands), and it sits next to **Continent shape**, which is now only a shape (realistic, long and winding, ring around a sea, shattered). "One great continent" and "twin continents" are gone from the shapes: they were numbers.
- **Where plates meet** raises a range along the leading coast of each drifting continent and belts inland where two plates close, in place of straight bands.
- **East coasts, west coasts and every coast** wander: some of a range stands in the sea as cliffs, some a little inland, some well inland.
- **Ice** (Orb, 20 December, `docs/ep/reviews/orb-planet-toy-ice-2026-12-20.md`): the ice cap is not a continent. A new setting, **Ice caps**, says which poles carry one (north and south, north only, south only, neither); a pole with none has sea ice. "Polar ice" is still how far the ice reaches, and its steps are now None, Small, Normal, Large, Ice age.

What the game's own generator could honour of this is World's to say.

"Today" is what the game's generator has now. Size is my guess at World's work: S a few days, M a week or two, L more.

### The planet

| # | Setting | Choices (the default in bold) | Today | What is new | Size |
| ---: | :--- | :--- | :--- | :--- | :--- |
| 1 | **Seed** | Any whole number, or Roll | Exists: every planet is a seed ("Planet 7") | A Roll button and a box to type one in | S |
| 2 | **Planet size** | Tiny, small, **medium**, big, huge | Five sizes are in the data. Small, medium and big are offered; tiny and huge are built and not offered (World's read of 19 December). Orb's own copy plays the small one | Offering tiny and huge once their look is proven | M each |
| 3 | **Land and sea** | Dry, drier, **as today**, wetter, ocean | World's Water dial: built, five steps, switched off on main | Switching it on | S |
| 4 | **Continent shape** | **Realistic**, snakey, super archipelago, one great continent, twin continents, ring round an inland sea, shattered | One recipe. With Research's plates switched on, coasts wander inside 14 plates and settle at about 60% land | Each shape is its own recipe for where land lies. Orb's first three, and four more | L |
| 5 | **How many continents** | One, two, **three to five**, six or more | Not a number anyone sets | A count the shape recipe aims for | M, with 4 |

### Mountains

| # | Setting | Choices | Today | What is new | Size |
| ---: | :--- | :--- | :--- | :--- | :--- |
| 6 | **Where ranges form** | **Where plates meet**, continents' east sides, west sides, along every coast, down the middle of continents, scattered | With plates on, ranges rise where two plates close. With them off, noise | A rule that places ranges by where they sit on a continent | L |
| 7 | **Mountains to flat land** | Plains world, few, **as today**, many, mountain world | Set by a handful of numbers. With plates on, mountains and highland are about 4.5 to 8% of the land | One dial over those numbers, from about 2% to 25% | M |
| 8 | **How tall and rugged** | Rolling, **as today**, towering | One height number and three for detail | A dial over them. It also sets how tall the peaks behind a fight stand | S |
| 9 | **Volcanoes and island chains** | None, **some**, many | With plates on, hotspots leave island chains and a volcanic score marks fields | A dial over the hotspot count and the score's line | S |

### Climate

| # | Setting | Choices | Today | What is new | Size |
| ---: | :--- | :--- | :--- | :--- | :--- |
| 10 | **Temperature** | Cold, cool, **as today**, warm, hot | World's Climate dial: built, off on main | Switching it on | S |
| 11 | **Polar ice** | None, small caps, **as today**, large caps, ice age | The caps' edges are numbers in the data; nobody can set them | A dial over those edges. "None" is Orb's "no cold climates" | S |
| 12 | **Rain** | Arid, dry, **as today**, wet, drenched | Rain is carried by wind and falls on ranges; one number biases it | A dial over that number. It moves deserts and forests together | S |
| 13 | **Forest cover** | Bare, thin, **as today**, thick | Follows rain | A second dial, so a wet world can still be open grassland | S |
| 14 | **Climate bands** | **Banded by latitude**, patchy, one climate everywhere | Bands, bent by height and rain | Patchy and single-climate worlds | M |

### Water on the land

| # | Setting | Choices | Today | What is new | Size |
| ---: | :--- | :--- | :--- | :--- | :--- |
| 15 | **Rivers** | None, few, **some**, many | Built and parked, switched off: about 4 to 5% of land cells carry a river | Landing it, then a dial over how much rain makes a river | M |
| 16 | **Lakes** | None, few, **as today**, many | Built: a walled valley on the fight's line holds a lake | A dial over how deep and wide a hollow must be | S |

### Cities and towns

| # | Setting | Choices | Today | What is new | Size |
| ---: | :--- | :--- | :--- | :--- | :--- |
| 17 | **Number of cities** | 0 up to twice the size's own count (**12** on medium, 4 on small) | World's Cities dial moves cities and towns together, from 0.6 to 1.5 times. Built, off on main | A count of its own, down to none | S |
| 18 | **Number of megacities** | 0, **1**, 2, 3, 4. One is the everyday step because Orb's sketch of a planet has one | None. There is one class of city | A new class: several times a city's reach, its own districts, the tallest towers, one great landmark | L |
| 19 | **Towns** | None, few, **as today**, many | 44 on medium, moved by the Cities dial | A count of its own | S |
| 20 | **Where they settle** | **Wherever suits**, coasts, rivers, plains, mountains and passes, spread evenly | Places are scored by ground and nearness to a coast | A dial over those scores | S |
| 21 | **City sprawl** | Tight, **as today**, sprawling | One radius for every city | A dial over the radius and how far suburbs run | M |
| 22 | **City variety** | Alike, **as today**, every city its own | Every city on every planet is laid from one plan and every town from one other, and each of a city's five bands lays the whole set of landmark towers again (World's read). That is why Orb saw the same skyscrapers repeat | More shapes drawn per city and a rule that no two neighbours match. This is Orb's item 4 of 19 December as much as a setting | M |
| 23 | **Roads between places** | None, **main roads**, a web | There is no road layer. Road paint is laid along the fight's own line | Real roads from place to place, laid on the planet, which stop at water and ice | L |

### The world's story

| # | Setting | Choices | Today | What is new | Size |
| ---: | :--- | :--- | :--- | :--- | :--- |
| 24 | **Landmarks** | Rare, **some**, many; and "one great landmark" on or off | Each place has landmarks from a list. A great structure is on paper only | A dial over how many, and the great structure as a class of its own | M; the great one L |
| 25 | **How worn the world is** | **Untouched**, weathered, old battlefield | Two numbers set how many buildings start damaged or fallen | A dial over them, and old craters laid before the match with the same rules a fight uses | M |

That is twenty-five rows. I count twenty-four settings, since the seed is how you ask for a planet and not a taste.

**Left out on purpose.** Time of day and weather belong to setting up a match, not to making a planet. Gravity and day length would change how a fight plays, which is Game Design's ground. What the ground is made of follows from the climate and the cities, so the crack styles of the ground toy come for free and need no setting.

## The rules it keeps

- **Random is a choice on every row,** and it is where every row starts. A row with a step picked keeps it when the rest are rolled; "Roll" lets it go again. The toy does it this way and has no separate pin.
- **Nothing is refused, and nothing is silently changed.** If the planet falls short of what was asked, one line says how: "You asked for 12 cities. This planet has room for 5." The player's mix is theirs (Orb, 1 December).
- **One planet, one code.** The seed and the steps make a short code a player can read out or paste. The same code makes the same planet on any PC, in a replay and over a home network.
- **A fight can always start.** However strange the planet, the game finds level land for the opening. If there is none at all, the planet is still made and the tool says that this one is for looking at.
- **Presets are only starting points:** a row of ready-made mixes that set the steps and leave them open to change. First six: Homeworld (as today), Archipelago, Desert world, Ice world, Megacity, Wilderness.
- **Every step can be checked.** World's rule for its three dials holds for all of them: each end of each setting is built on a list of seeds and must pass the world's own checks, or the end is pulled back.

## For the campaign and for versus

- **Versus and custom games get the whole tool.** This is where Orb asked for "lots of customization".
- **The campaign rolls its own.** A story's planet is rolled from the story's seed with a narrower mix, so it is "tailored but still random": every campaign planet has one megacity, several cities, towns and landmarks, as Orb sketched. Whether a player may bring a planet code into a new story is Game Design's to rule. I'd allow it after a first story is finished.

## The tool as a toy

One HTML file in `prototype/planet-toy/`, like the ground and view previews. Code-drawn, nothing downloaded, the AI line at the top.

- **Left: the planet.** A globe you drag to turn, with a switch to a flat map. Land, sea, ice, the climates in flat colour, ranges shaded, cities, megacities and towns as marks of three sizes, roads as lines.
- **Top: the seed,** a Roll button, the presets, and the planet's code to copy.
- **Right: the six groups as cards.** One open at a time. A folded card says what is chosen in words. Each setting is a row of named steps with Random first and a pin at the end.
- **Under the globe: what you got.** Land and sea shares, the share of mountains, each climate's share, how many cities, megacities and towns were placed, and any line that says where the planet fell short.
- **A second look:** pick a spot on the globe and see a strip of it side-on, as a fight would, with its skyline.

**How true it is to the game.** Research's own planet code, which World's plates were ported from, is in the repo in JavaScript (`research/planet-gen/`). I'd build the toy on it wherever a setting already has numbers there, so that what Orb sees is close to what World would make, and mark every setting whose toy version is my own invention. The four shapes, the range rules, megacities and roads will be inventions at first.

## What I'd build first

| Step | What | Why first |
| :--- | :--- | :--- |
| 1 | **The toy,** with all twenty-four settings | Orb judges the settings by trying them. A setting that isn't fun to turn gets cut before anyone ports it |
| 2 | **The seven that are built,** switched on in Orb's copy with the seed: size (small and medium), land and sea, temperature, cities, towns, lakes, rivers | Little new generator work, and it puts a real planet picker in a build quickly |
| 3 | **The nine that are dials over existing numbers:** polar ice, rain, forest, mountain share, height, volcanoes, where places settle, sprawl, how worn | Small each, and they give Orb's desert world and ice world |
| 4 | **The eight that are new work:** continent shape and count, where ranges form, climate bands, megacities, roads, city variety, landmarks | The big ones. Each needs the overhaul plan's ground under it first: roads and megacities are also where the lake, ice and repeated-tower bugs live |

Step 4 is where this page meets the overhaul plan, which is my next job.

## Open, and whose it is

| Question | Whose |
| :--- | :--- |
| Is twenty-four too many for a player? I'd show six on the first screen (shape, mountains, temperature, land and sea, cities, megacities) and the rest behind "More" | Orb, after the toy |
| The names of every step | Narrative and Legal |
| What a megacity is, in numbers: how big, how tall, how many districts | World and Art, with Game Design |
| Whether the great landmark is in at all | Orb. It is still a sketch, and Legal has rules for its shape |
| Whether Research's plates become the game's ground, since shape and ranges lean on them | World and Research, in the overhaul plan |
| What each setting costs a frame and a loading screen | Performance, per step |
| Planet codes typed by a player | Legal. A code is digits and letters the game makes, not free text |
| A custom planet in a campaign story | Game Design |
