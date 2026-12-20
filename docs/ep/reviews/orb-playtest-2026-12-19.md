# Orb's playtest of a6e1b168 (19 December 2026): two Pile-On games

Orb's words, verbatim. The 19 screenshots are in Orb's homework (homework/Files/playtest-2026-12-19, not committed: they show fighters). Note: this copy predates the road fix (streets-laid), the place mask, the crater cut-only rule, the ground scars and the landmarks cache, so items 1 to 3, 11 and 14 may already be partly fixed on main.

> attached images:
> 1) roads visible rotate with the camera. the 'T' intersection followed the camera's movement when the swing happened.
> 2)same as 1
> 3)same as 1; additionally the rooftops of these buildings are being visually culled far too aggressively. the whole point of culling buildings is so they don't obstruct the camera, but it looks very distracting when buildings in the background, behind the fighters, starts being culled.
> 4) the camera angle is a lot better when flying up high, it could even be slightly more aggressive. this shot is exactly what I wanted to happen. some retuning on the city generation could lead to more varied city blocks, the city seems to have a repeated pattern of the same skyscrapers, which could be immersion breaking. lets keep tuning this, I'm absolutely pleased with what I'm seeing.
> 5) distorted textures seen on buildings occasionally, look at the windows on the center building
> 6) another example as described in 3: the building behind my fighter is being culled, even though it wouldn't block the player's line of sight. buildings blocking the camera should be culled, but it looks too much like the building collapsing. I didn't get to enjoy the skyscraper collapsing (see the pile of debris in the foreground) because it was culled when I knocked an opponent into it. can we try another method of culling buildings? can we modify the way it looks right now to include a transparent model of the building? I like the way it looks right now but it makes it slightly confusing to tell where buildings actually are when they're constantly disappearing.
> 7) generated buildings and roads are in lakes
> 8) roads on the polar ice sheet lol
> 9) sky atmospherics color visible through buildings doesn't look good
> 10) opposite of 9, here's where distant buildings appear through hazy atmospherics, this looks great.
> 11) this is the worst crater I've ever seen, lets work out a way to avoid this ugly texture smearing and make a crater look like its actually blasted out layers of the terrain. the straight lane divider dash marks are zig zagged from this smearing, this sort of distortion must be avoided and a solution to this occurrence must be engineered.
> 12) 22.5 degrees looks great, I think this is the magic number, I liked setting 1 for the "**Ctrl+F5** where the ground sits"
> 13) trees are flat cutouts, didn't like this
> 14) same general bug from 11: another crater that got wiped by the road, and now the road has a weird zig zag appearance. I will write a bug report at this moment in my game.
> 15) some fighters defeated by energy blasts stay stuck in midair.
> 16) strange flat buildings, I don't remember ever seeing flat buildings before
> 17) there was a row of buildings here, the camera changed and the fight headed there, but the buildings have been physically culled. I think early on in development, I said something along the lines of "no walls". This is a thorn in my side at this point because {{I was talking about the invisible walls encountered at the edges of the screen in classic titles like [two 2D fighting series, named]. These games have a mechanic where one player will be pushed to the edge of the screen and cannot back up any further, and I really dislike this mechanic. However, at this stage in development, we have thoroughly escaped from that situation. Taking the fight around the entire planet is exactly the solution engineered to avoid this mechanic. I WANT BUILDINGS TO HAVE COLLISIONS. Being backup up against a building in a fight is far different in our game, there is no invisible wall, but the visible walls should impede your movement.}}
> 18) more flat buildings, they appear to be full size along one x or y axis but not the other
> 19) building debris arranged in long strips, lets rework this debris to look better and more resemble a ruined skyscraper's demolished footprint
>
> I want the world generator tightened up. craters still appear to shake and wave during camera movements. craters are looking great, I'm very impressed. the slides need a lot of work, I have not seen a slide that I liked in game yet. craters and slides need to have more permanence, the road parallel to my fighter seems to wipe them out, the camera shifts always make terrain destruction ripple and wave, I left some bug reports. I want a big time pass on the world generation, a player should have some granular control over world generation. Collaborate with my stand-in to create a planet generation tool for the campaign and/or versus. Players should be able to quickly create a randomized planet with a seed, and additional options and toggles to fine tune for their liking. Please try to think of around 15 individual settings but don't strictly limit, include things like: where mountain ranges form (continents' east sides, continents' west sides, random); overall continent shape (realistic, snakey, super archipelagos, [...insert more here...], random); ratio of mountains to flat land; number of cities; number of megacities;
>
> I want the world generation improved significantly, I really like how far its come and an overhaul seems necessary to respect the craters and terrain destruction. I keep getting some frame drops during the camera rotations especially in cities. camera movements must not cause the terrain to quiver.
>
> I played two pile-on games. I completed every file in the urgent folder. Please collaborate with my stand-in to put a big engineering push on making the world gen something really satisfying, and make sure the terrain fully supports our upgraded terrain destruction.

## Routing

| # | Item | Lead | With | Note |
| :--- | :--- | :--- | :--- | :--- |
| 1-3 | Roads turn with the camera | Rendering | World | streets-laid (1d6271642) is after this copy; check on main |
| 3, 6, 17 | Building culling: too aggressive behind the fighters; reads as collapse; try a transparent model | Rendering | Camera | Orb asks for transparency here |
| 4, 12 | Camera: high view right; tilt 22.5 and Ctrl+F5 step 1 as defaults; maybe slightly more | Camera | | |
| 4 | City variety: repeated skyscrapers | World | Art | part of the world-gen push |
| 5 | Distorted window textures | Rendering | Art | |
| 7, 8 | Buildings and roads in lakes; roads on the polar ice | World | | world-gen push |
| 9, 10 | Sky colour through buildings looks bad; haze through distant buildings looks great | Rendering | Art | |
| 11, 14 | Crater smearing; road dashes zig-zag; craters wiped by the road | Rendering | World | streets-laid and cut-only are after this copy; the smear needs its own fix |
| 13 | Trees are flat cutouts | Rendering | Art | |
| 15 | Fighters felled by energy blasts stuck mid-air | Encounter | Combat, Simulation | bug |
| 16, 18 | Flat buildings (full size on one axis only) | World | Rendering | bug |
| 17 | BUILDINGS HAVE COLLISION | Game Design | Simulation, Encounter, World, Combat | ADR 0015 |
| 19 | Debris in long strips; should read as a demolished footprint | World | Rendering | heap records (pending) is the start |
| - | World-gen overhaul and a planet generation tool (~15 settings, seeded) | Stand-in | World, Research, UI | the big push |
| - | Terrain must support destruction: permanence; no quiver on camera moves; slides need work | Rendering | World | |
| - | Frame drops during camera rotations in cities | Performance | Rendering | |
