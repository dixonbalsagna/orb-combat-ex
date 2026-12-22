# Make a planet (the screen, on paper)

UI & UX, 2026-12-21, on the EP's brief under `docs/ep/proposals/planet-and-ground.md`. **Paper only: nothing built.** Sources: the stand-in's `planet-tool-design.md`, the planet toy and its README (Orb's later changes win), World's `planet-while-you-choose.md`, Narrative's `planet-tool-labels.md`.

## 1. The page

One page, "Planet". The globe on the left, short rows on the right, the buttons along the bottom. Pad first; nothing needs a mouse or a keyboard.

```
  Planet 41                                            
 ┌───────────────┐   Seed               41            
 │               │   Planet size        Medium        
 │     globe     │   Land and sea       Random: More sea
 │               │   Temperature        ● Hot         
 └───────────────┘   Cities             Random: 12    
  5 continents.      Towns              Random: Normal
  Land 30%.          Lakes              Random: Few   
  12 cities, 44 towns.  More settings   
  (X) New planet   (Y) Last planet   (A) Keep   (B) Back   (Start) Use this planet
```

- **One press makes a planet:** X. A new seed; every Random row rolls again; held rows stay.
- **Every row starts on Random,** and shows what it landed on: "Random: More sea". Planet size is the exception, as in the toy: it stays on Medium until chosen.
- **Holding:** step left or right to any named step, or press A on a Random row to keep what it landed on. A held row has a filled dot and no "Random". Step back to Random to let it go. There is no separate lock button.
- **Y, Last planet:** people roll past a good one. The last ten are kept while the page is open.
- **Only rows the game honours are listed.** A row that changes nothing is never shown.

| Pad | Keyboard | Does |
| :--- | :--- | :--- |
| Up, Down | Up, Down | Choose a row |
| Left, Right | Left, Right | Step the row (Random is the first step) |
| A | Enter | Keep what this row landed on; on Seed, type a number; on More settings, open it |
| X | R | New planet |
| Y | Backspace | Last planet |
| LB, RB | Q, E | Ready-made mixes: Standard, Archipelago, Desert world, Ice world, Megacity, Wilderness |
| Right stick | drag | Turn the globe |
| B | Escape | Back |
| Start | the Use button | Use this planet |

- **Seed on a pad:** A opens a digit picker (up and down change a digit, left and right move along), as arcade initials are entered.
- **Planet code:** the seed alone remakes a planet only when every row is Random. With any row held, the code carries both. It is shown small under the globe, can be copied, and on a keyboard pasted. A pad cannot type one, and over a home network it does not need to (section 3).

### Which rows, when

| Version | First screen | Behind "More settings" |
| :--- | :--- | :--- |
| **First (what the game can honour now)** | Seed, Planet size (Small, Medium, Big), Land and sea, Temperature, Cities, Towns, Lakes | none |
| With rivers switched on | the same | Rivers |
| **The whole toy (25 settings)** | Seed, Planet size, then Orb's seven: Land and sea, Number of continents, Continent shape, Mountains or plains, Temperature, Cities, Megacities | the rest, in the toy's six groups |

More settings opens one group at a time; a closed group says in words what is held in it.

Mock-ups, with a globe from the planet toy and not the game: [the page](img/make-a-planet/ready.png), [while it is made](img/make-a-planet/making.png), [the friend's card](img/make-a-planet/friend.png).

## 2. The globe

**What it must be true to**

1. **The planet shown is the planet fought on.** It is drawn from the game's own generator for that seed and those settings, never from the toy's or a stand-in picture.
2. **It reads like the small map in the fight:** the same land drawing and colours (`UiGlobeLand`), so a player knows their coast when they see it again. Cities are added as marks of three sizes.
3. **Seen from outside,** north up, east to the right (the toy was mirrored once; a check should hold this).
4. **It never turns by itself.** The right stick turns it. Nothing spins, pulses or fades.
5. **The lines under it say only what the game computed:** continents, land share, cities and towns placed. Where the planet could not give what was asked, one plain line says so: "You asked for 24 cities. This planet has room for 9." Nothing is refused and nothing is changed quietly.

**While the real planet is being made**

World's plan makes it while you choose. On this page:

1. X: the title and rows change at once to the new planet.
2. The globe becomes a plain sea-coloured disc in one cut, with "Making the planet…" and the loading screen's bar under it.
3. Rows stay live. Rolling or changing a row again drops the unfinished one: the latest choice wins.
4. When it is ready, the land appears in one cut.

**Never** the old planet under the new name, and never half a planet. Start before it is ready goes to the loading screen as today, with the work already done counted.

**The wait matters more here than anywhere.** Rolling is the fun, and today's planet is made on the main thread in small slices: by World's figures (1.1 to 1.7 s of native work, about 5 ms a frame) that is several seconds per roll on a medium planet, longer on big. That is an estimate from their numbers, not measured on this page. It wants World's worker thread. Their first cut stands the menu's background match still while it builds; **this page covers the screen, so here that costs nothing to see.**

**For World:** can the first part of the build (continents, sea, climate) hand back a coarse globe before the rest is done? If so the disc could show true coasts within a second and the places a little later. If it could differ at all from the finished planet, no.

## 3. Where it lives

| Where | Who chooses | What the others see |
| :--- | :--- | :--- |
| **Versus, one PC** | The set-up page's "Planet size" row becomes "Planet": "Planet 41, Medium". X on it rolls without leaving; A opens the page | Same screen |
| **Versus, two on one PC** | Whoever drives the menus. The second pad does nothing here | Same screen |
| **Pile-On or versus, hosting** | The host, on the same row | The friend's "Before you join" card shows the host's globe, "Planet 41" and the code, to look at only. Their PC makes the planet from the host's seed and settings, and the two builds are compared before the match, as now |
| **Campaign** | Nobody: the story rolls its own, from a narrower mix | The story's globe, to look at. Whether a player may bring a planet code into a story is Game Design's |

A player who never opens the page gets what they get today: a planet, made for them.

The report a player saves already names the planet ("Planet 41"); it should carry the code too.

## 4. Craters on the small map

**Yes for the big ones, no for the rest.** A crater's radius is 160 units for an ordinary hit, at most 600 for any ordinary blow, and up to 8,320 for the largest special or top-tier one (`sim/world/crater.gd`). Across on the map, from the planet's size round:

| Crater radius | Medium planet, map 216 px | Small planet, map 216 px | Medium planet, map 154 px |
| :--- | ---: | ---: | ---: |
| 160 (ordinary hit) | 1.4 px | 2.7 px | 1 px |
| 600 (largest ordinary) | 5 px | 10 px | 4 px |
| 2,000 (a big special) | 18 px | 33 px | 13 px |
| 8,320 (the most) | 74 px | 137 px | 52 px |

**The rule I'd try**

- Show a crater only once it is **4 px across or more.** Anything smaller would be grit, and a long fight makes thousands.
- A flat darker disc of the ground with a thin paler rim. No glow, pulse or appear-effect: it is there on the next redraw.
- **Under the red line, always.** Land, then craters, then cities, then the ring, then the flights, then the marks. The line keeps its dark edge, so it reads across a crater.
- A city inside a big crater loses its mark's fill (an open ring): the map then says what happened without counting anything.
- The match-over card's two large globes show the same, and there they have room to be read: the fight's damage with the flight drawn across it.

**How:** the map already reads the planet; the craters are the sim's own records (`S.store`, position and radius), read and never written, redrawn only when their count changes. **Not** baked into the land picture, whose cells are too coarse for them.

**To settle:** whether 4 px is right is for a still of a real fight; whether the darker disc fights the red line in the colour-blind presets is Accessibility's read.

## 5. Every word, for Legal

Already cleared in the game: "Planet size", "Planet {planet}". Cleared for the toy (RL-415, RL-417, RL-437, RL-461): the setting and step names and the mix names; they are listed so they can be read again for the game.

| Where | Words |
| :--- | :--- |
| Page and row | "Planet", "Planet {planet}, {size}" |
| Rows | "Seed", "Planet size", "Land and sea", "Temperature", "Cities", "Towns", "Lakes", "Rivers", "More settings" |
| Sizes | "Small", "Medium", "Big" |
| Land and sea | "Mostly land", "More land", "Normal", "More sea", "Mostly sea" |
| Temperature | "Cold", "Cool", "Normal", "Warm", "Hot" |
| Towns, Lakes | "None", "Few", "Normal", "Many" |
| Rivers | "None", "Few", "Some", "Many" |
| Row state | "Random: {step}" |
| Mixes | "Standard", "Archipelago", "Desert world", "Ice world", "Megacity", "Wilderness" |
| Buttons | "New planet", "Last planet", "Keep", "Back", "Use this planet" |
| Under the globe | "{n} continents.", "1 continent.", "Land {p}%.", "{c} cities, {t} towns.", "Making the planet…" |
| Shortfall | "You asked for {a} cities. This planet has room for {b}.", "You asked for {a} towns. This planet has room for {b}." |
| Code | "Planet code: {code}", "Copy code", "Paste a planet code", "That code is not a planet code." |
| Friend's card | "Your friend chose this planet." |

The other toy rows' words come in with their rows.

## Open

| Question | Whose |
| :--- | :--- |
| The first screen's seven rows | Orb |
| A coarse globe early, and the wait per roll on each size | World, Performance |
| Ten planets back with Y: enough? | Orb |
| A code brought into a campaign story | Game Design |
