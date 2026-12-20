# The world-generation overhaul: an ordered plan

Orb's stand-in, 19 December 2026, for the EP. **A proposal: nothing here is built, ruled or approved.** Made with AI assistance. Read, not run: Orb's playtest of 19 December and three of its screenshots, World's two pages of today (`docs/world/gen-today.md`, `docs/world/playtest-1219.md`), Rendering's ground plan (`docs/rendering/ground-b-plan.md`), Research's hybrids, Art's crater wall bands, World's heap and crater pages, and the commits since Orb's copy a6e1b168. Where this page gives a cause or a count, it is the owning director's, and it says whose.

## What Orb asked for

> I want the world generation improved significantly, I really like how far its come and an overhaul seems necessary to respect the craters and terrain destruction.

> craters and slides need to have more permanence, the road parallel to my fighter seems to wipe them out, the camera shifts always make terrain destruction ripple and wave

> camera movements must not cause the terrain to quiver.

> make sure the terrain fully supports our upgraded terrain destruction.

## The plan in one table

Five stages. Each is a set of small parks, each park alone behind its own switch, with a check and a look at it before it lands. The stages overlap: stage 1 and stage 2 start now; stage 3 starts when World's stage 1 parks are in.

| Stage | What Orb gets | Lead | Starts |
| :--- | :--- | :--- | :--- |
| **0. Already on main** | Five of the nineteen items, in the next copy | - | Done |
| **1. Stop the faults** | No slivers, no houses in the sea, no roads in water, no repeated towers, debris that stays and looks like a fallen building | World | Now |
| **2. Ground that keeps what a fight did to it** | Craters and slides that never ripple, are never wiped, and look blasted out of layers | Rendering | Now |
| **3. A better planet** | Real mountain belts and coasts, cities that differ, megacities, rivers, roads that go somewhere | World | After stage 1 |
| **4. The planet tool in the game** | Seed, settings, a globe, a code | UI | After the toy and stage 3's first parks |

## Stage 0: fixed on main since the copy Orb played

Orb played a6e1b168. These landed after it and are on in Orb's state, so the next copy should show them. Each wants Orb's eye once, because none has been seen by Orb.

| Orb's item | What landed | Whose |
| :--- | :--- | :--- |
| 1, 2, 3: roads turn with the camera | Streets are painted on the line they were laid on, and stay in their towns through any turn | Rendering, World |
| 8: roads on the polar ice | The same change. World's probe finds no painted road on ice on six planets | World |
| 14: a crater wiped by the road | The same change: a road no longer runs along the heading across open country, so it can no longer repaint over a crater there | Rendering |
| Town greys on open ground near the fight | Ground near the fight draws its own land except round actual towns | Rendering |
| A crater inside a crater stood on a raised disc | Craters only cut: a crater's floor never lifts ground, and the deepest cut wins | World |
| A beam's scar and a slide's cracks moved in a turn | They stay where they were made | Rendering, Art |
| The half-second stall with two players | Each place's skyline is kept and reread only where something changed | World |

## Stage 1: stop the faults

World measured the causes today. These are World's findings and fixes, in World's order, with the two Rendering items that belong with them.

| # | Park | Orb's item | Cause (World's read) | The fix | Owner | Size |
| ---: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1.1 | **No sliver buildings** | 16, 18 | Buildings are laid on a flat map measured from the match's first line, so widths shrink with distance from it. 200 to 525 buildings a planet are under half their width | Widen each building's map width by the same factor when it is laid | World | S |
| 1.2 | **No buildings in the sea** | 7 | A street building is checked for dry ground only along the line, not at its own spot. 5 to 48 a planet stand in the sea | Check each at its own spot | World | S |
| 1.3 | **No road paint in water** | 7 | Paint covers a district's whole stretch, so where a coast or lake cuts a district the road runs into it | No street paint on standing water; World can cut the stretch if Rendering prefers data | Rendering, World | S |
| 1.4 | **One set of landmark towers a city** | 4 | A city's plan lays five bands and each band lays the whole set of landmarks: about four copies of every tower | Landmarks in the middle band only | World | S |
| 1.5 | **Debris that stays, in the shape of what fell** | 19 | A fallen house writes its heap into the fight's strip by column, and the turntable never moves those columns. So after a turn the heap is left behind as a long strip | Each fallen building's heap is a record on the planet, the size of its footprint | World, with Netcode and Rendering | M |
| 1.6 | **A flat building is never laid again** | 16, 18 | - | A check in CI: no building on any of six planets is under 70% of its drawn width; none stands in water | World, Tools | S |

**Acceptance for the stage:** World's probe of today run again reads 0 slivers under 70%, 0 buildings and 0 road points in standing water, and at most one of each landmark a city, on its six planets. Each park moves the planet's golden, so they land in one planned window. Orb sees stills of screenshots 7, 16, 18 and 19's places before and after.

## Stage 2: ground that keeps what a fight did to it

Orb's three complaints are one rule, the one in the ground plan: **the ground's shape and marks depend only on the place and on what was done to it, never on the camera or on the fight's line.** Rendering's parks already follow it. This stage orders them by what Orb named.

| # | Park | Orb's words | What it is | Owner | Size |
| ---: | :--- | :--- | :--- | :--- | :--- |
| 2.1 | **Nothing ripples when the camera moves** | "camera shifts always make terrain destruction ripple and wave" | The crater fix of 17 December took the worst of it. What is left needs a probe on Orb's new copy: a still crater and a still trench, filmed through a swing and a climb, with every vertex's movement measured. My guess at the remaining cause is the ground's detail changing with distance from the camera where a mark lies; the fix is that a mark's shape is worked out exactly at every level of detail | Rendering | M |
| 2.2 | **A dug place is drawn as layers** | "make a crater look like its actually blasted out layers of the terrain"; "the straight lane divider dash marks are zig zagged" | Art's ruling of today: anything dug more than 8 units is drawn as bands of topsoil, subsoil and rock at fixed depths, with no ground pattern, paving or lane dashes on it. That ends the smear and the zig-zag dashes together | Rendering, Art | M |
| 2.3 | **Cracks in the ground's own pixels** (G0, G1) | "the cracked ground system needs a full overhaul" | The ground toy's rules, slides and power-ups included | Rendering, VFX | M |
| 2.4 | **Slides worth looking at** | "I have not seen a slide that I liked in game yet" | The toy's slide: a trench with a raised edge and a heap at the far end, edge splits, a herringbone of spurs, a fan where the body stopped, and thrown earth or sand on soft ground. Drawn with 2.2's layers. It needs the game's trench record to carry where the body stopped and how fast it went | Rendering, World, VFX | M |
| 2.5 | **Depth on healthy ground** (G2a to G2c) | "it just looks flat and depthless" | Art's targets: a fixed-size pattern, slope shading, haze in steps, the near band's own colour | Rendering, Art | M |
| 2.6 | **Grooves you can see into, and broken pieces** (G1c, G1d) | "if we can minimize the draw time with some creative novel solutions we should engineer this" | Research's two hybrids, measured at about half a millisecond on the weak chip | Rendering, Research | M |
| 2.7 | **A map of the damage near the fight** | "craters and slides need to have more permanence" | Marks beyond the nearest sixteen keep their look; overlapping wreckage is one field; long cracks are kept | Rendering | M |
| 2.8 | **Every mark is a record on the planet** | the same | A sweep by World: craters, trenches, scorches and scars already are; heaps become so in 1.5. Anything a fight writes into the strip by column is found and moved to the planet's store, so no turn can leave it behind | World | S to find, M to move |

**Acceptance for the stage:** a staged fight leaves a crater, a slide, a scar and a fallen building in a town; the course then turns three times and the camera climbs and dives. In stills taken before and after, every mark is in the same place on the planet with the same outline, no road paint lies over any of them, and a still mark moves less than a pixel a frame. Both modes of the tester-safety read pass. Orb plays it and says whether a slide is finally one they like.

## Stage 3: a better planet

World's own read: "Variety inside places is thin: one archetype for all cities, so the tool's city settings are worth little until each city can differ." So variety comes before the settings that lean on it.

| # | Park | What it is | Owner | Size |
| ---: | :--- | :--- | :--- | :--- |
| 3.1 | **Every city its own** | Each city draws its own mix from the seed: its height scale, its shapes' shares, which landmarks it has. Art says which shapes may share a city. Towns get more than one plan | World, Art | M |
| 3.2 | **Research's plates as the game's ground** | The second land generator is written and switched off. Research says turning it on is mostly one switch, and lists what that costs: a planned golden window; a planet's bake of about 1.7 to 2.6 seconds at medium; a retune of the climate, which reads drier on the new ground; a check of the fight ring's step limit; a look gate; and QA re-reading the town bands. World owns all of it | World, Research, QA, Performance | L |
| 3.3 | **Megacities** | A new kind of place: a wider reach, its own plan, its own count. One on every campaign planet, as Orb sketched | World, Art, Game Design | M |
| 3.4 | **Rivers** | Written and parked, off. Land it; buildings and roads then respect rivers as they do the sea | World | M |
| 3.5 | **Roads between places** | Today there is no road layer. Roads become records laid on the planet from place to place, stopping at water and ice, with a bridge where a river is narrow | World, Rendering | L |
| 3.6 | **The three dials that exist, switched on** | Cities, climate and water are built and off. Each end timed and gated | World, Performance | S |
| 3.7 | **The nine easy dials** | Polar ice, rain, forest, mountain share, height, volcanoes, where places settle, sprawl, how worn. Each is a dial over numbers the generator has | World | S each |
| 3.8 | **Continent shapes and where ranges form** | Orb's two named settings. Built after Orb has tried them on the planet toy and said which shapes and rules are worth having. They sit on 3.2 | World, Research | L |

**Acceptance for the stage:** each park is checked at both ends of its range on World's list of seeds; a fight can start on every planet made; the planet's bake stays inside the loading budget Performance sets; and the look gate passes on four places a park changes.

**The order inside the stage:** 3.1 first, because Orb named repeated towers and because every city setting is hollow without it. 3.6 and 3.7 beside it, since they are small. 3.2 next, as its own window. Then 3.3 to 3.5, then 3.8.

## Stage 4: the planet tool in the game

| # | Park | What it is | Owner | Size |
| ---: | :--- | :--- | :--- | :--- |
| 4.1 | **The toy** | `prototype/planet-toy/`: every setting, a globe, a code. Orb says which settings and steps survive | Stand-in | Built today |
| 4.2 | **The Custom planet row** | The mode list already has the row, marked Coming. A page with the seed, Roll, the six settings up front and "More" | UI | M |
| 4.3 | **A picture of the planet before the match** | The planet map the HUD already draws, shown on the setup page | UI, World | M |
| 4.4 | **A planet code** | Seed and steps as one short code; the same code is the same planet on every PC and in a replay | World, Netcode, Legal | S |
| 4.5 | **Loading that says what it is doing** | A planet with rivers, roads and more places takes longer to make. The wait shows its steps | UI, Performance | S |

## What the settings would cost: World's read of the toy

World read every setting in the planet toy on 19 December, relayed by the Executive Producer. **None is one the generator could never honour.** Five carry a cost, and each lands on a park above.

| Setting | The cost (World) | What it means for the plan |
| :--- | :--- | :--- |
| **Megacities, and 24 cities** | Buildings are most of the work at the start of a match: about 3,000 on a medium planet, a start of 7 to 9 seconds. Four megacities could double or triple that. Not measured | 3.3 starts with a measure of the start, and Performance sets what a planet may cost before megacities get a count above one. 4.5, a wait that shows its steps, matters more |
| **One great landmark** | On the fight's line a building is a box one lane deep. A truly huge landmark is scenery off the line, or new collision work | Scenery first: a great landmark stands beside the line and is seen, not hit. One that can be hit is its own brief, after ADR 0015's buildings |
| **Towering with Mountainous** | The ring's slope limit and steep ground mean fewer places than asked | The tool says so, as the toy does: "You asked for N. This planet has room for M." That line belongs in 4.2 |
| **Old battlefield** | Thousands of pre-made craters need a cap | A cap in 3.7's "how worn" dial, set with Rendering against stage 2's ground, which has to keep them |
| **Rivers** | Written and switched off. The toy's notes called them built; that line is fixed | 3.4 stands as written |

World is also parking a fix that keeps buildings off ice and mountains, so the toy's rule (no place on ice or a peak) holds in the game. It belongs with stage 1's parks and their one golden window.

## Beside the plan: Orb's other items of 19 December

They are routed already and are not world generation, but they touch the same ground, so their owners should know this plan exists.

| Orb's item | Lead | Where it meets this plan |
| :--- | :--- | :--- |
| Buildings have collision (ADR 0015) | Game Design, Simulation | A building's true width (1.1) is now also a wall. 1.1 lands first |
| Buildings culled behind the fighters; try a transparent model | Rendering, Camera | With collision, a building the camera hides is still solid. The player must be able to tell where it is |
| Trees are flat cutouts | Rendering, Art | 2.5's sized details are the same family of work |
| Frame drops turning in cities | Performance | Performance is measuring it now. 3.1 and 3.3 add buildings, so their gates carry a frame-time line |
| Sky colour through buildings; distant buildings through haze | Rendering, Art | 2.5's haze rule |

## What I'd ask the EP to decide

1. **Whether stage 1 lands as one golden window.** World's three small parks each move the golden. One window is cheaper to gate than three.
2. **Who runs 2.1's probe, and when.** It is the item Orb has named in three playtests running, and it needs a quiet machine.
3. **When 3.2 gets its window.** It is the largest single change to what a planet is, and continent shapes and range rules wait on it.

## Where I may be wrong

- **2.1's cause is a guess.** Rendering's probe decides it.
- **Sizes are mine,** read off the owners' pages where they gave one and guessed where they didn't.
- **I opened three of Orb's nineteen screenshots** (7, 18 and 19, of the eight the EP named) and took the rest from Orb's words.
- **I have not read the generator's code.** Stage 3 follows World's own page of today.
