# The campaign's planet map: three directions

**Draft for Orb, by Orb's stand-in, 10 December 2026.** Made with AI assistance. Orb: "ideally I want a stylized map based on the generated planet per campaign". Three sketches of the campaign screen, each with the same panel on the left and a different map on the right. Open each picture in a browser. Nothing here is in the game.

| | Picture | In one line |
| :-- | :--- | :--- |
| **A** | [The band](../../../prototype/campaign-toy/sketches/map-a-band.svg) | The ring you are flying, unrolled and seen side-on, as the game itself is played |
| **B** | [The globe](../../../prototype/campaign-toy/sketches/map-b-globe.svg) | The whole planet as a ball of dots, with the trail of every episode drawn on it |
| **C** | [The episode cards](../../../prototype/campaign-toy/sketches/map-c-cards.svg) | The arc as three episode cards, like a season's listing, with a small flat map underneath |

And [the globe again on a different planet](../../../prototype/campaign-toy/sketches/map-b-globe-planet-12-medium.svg), to show that a new seed gives a new map with no hand work.

## 1. What the map is for, and the one question

The campaign design says there is no map screen: inside an episode the next fights are places along the ring you are flying, and you choose by flying to one (`docs/design/campaign.md` section 2.3). Orb now wants a map for each campaign, and Orb's word leads.

I have drawn the map as **the campaign screen between fights**: where you pick the episode, see how far the story has gone, see what damage has carried over, and see where your partner is. Inside an episode it shows the same things from the pause menu, and choosing stays in the world, by flying. I think that keeps the best of both: the map never becomes a list you pick fights from, and flying somewhere stays the choice.

**The question for Orb:** on the campaign's map, do you also want to choose your next fight inside an episode, or should the map only show you where the fights are while you choose by flying to one?

## 2. How the sketches were made

**From the generator's data, not painted.** World exported five planets from the real generator today (`docs/world/campaign-map-data/`). A small script reads one of those files and draws all three sketches (`prototype/campaign-toy/tools/make-map-sketches.mjs`). Give it another planet file and it draws that planet instead.

- **Real:** the land (each dot is a patch of the planet's own ground), every city and town and where it stands, the mountain peaks, the ring a match opens on with its real skyline, and which places that ring passes.
- **A sample:** which places were flown to, who won, which places are worn, where the two players are, and whose home is where. The game would fill these in from the campaign's saved state. The sample keeps the campaign's own rule for a choice: places a short flight away, in each direction.
- **Names:** the generator holds no names. Planet 7 has nine that World and Legal have kept (Bellgate with its Bell Tower, Kilnstead, Farwatch, Netmend, Longwater, Furrowlea, Deepholt, Sunwaste, Anvilfell). Every other name on the sketches is a placeholder from World's old list, there only so the pictures can be talked about. A map of unnamed places is hard to read, so **naming every place on every planet is a need the map creates** (section 6).

**The marks are the same on all three,** and each meaning is a shape, never a colour:

| Mark | Means |
| :--- | :--- |
| Square, small dot | A city, a town |
| Solid, half-filled, hollow with a slash | Standing, damaged, fallen. These are states of the place and its buildings. Nothing on any map counts people |
| Ring with a centre, diamond | You, player two |
| Dashed circle | A place you can fly to for the next fight |
| Double ring | A fighter's home, where an episode ends |
| Solid line, dotted line | The episode being played, an episode already aired |

## 3. The three directions

### A. The band

The ring you are on, opened out flat with you in the middle. Its skyline is the ring's real heights, its colours are the real ground, and the cities and towns stand on it where the ring passes them. A small globe in the corner shows where the ring runs on the planet.

| The player reads | How well |
| :--- | :--- |
| **Where the next fights are** | Best of the three. Left on the band is left in the game, so "the duel is two towns to the right" needs no translating |
| **The route flown** | The row of five boxes underneath: which fights are won, which is now, where the last one is |
| **Damage carried over** | Good along this ring, where each place shows its state as its own shape. Places off the ring appear only as a line of text |
| **Where a partner is** | Very good. The two players sit on the same strip, so "they flew the other way" is plain to see |
| **Which planet this is** | Weak. Every planet's band looks much like another's, and the small globe is doing that job alone |

- **Costs least.** UI calls a strip that scrolls and wraps "the cheapest and truest picture" of our world, and UI built and parked a strip like it in October for the older run mode.
- **Its limit:** it shows one ring. When the ring turns between fights, the band changes under you, and a place that is off the ring is not on the band at all. Bellgate is on none of planet 7's three opening rings.

### B. The globe

The planet as a ball of evenly spaced dots, turned to face where the story is. The trail of the episode being played is a solid line, an aired episode a dotted one, the choices ahead are dashed, and the ring you are on runs faintly all the way round. A second, smaller globe shows the far side, so nothing is hidden.

| The player reads | How well |
| :--- | :--- |
| **Where the next fights are** | Good. Dashed lines run from you to each choice. Which way to fly takes a moment longer to read than on the band |
| **The route flown** | Best of the three. The whole arc is one picture: where each episode went, and where the next one waits |
| **Damage carried over** | Best of the three. Every worn place on the planet shows, wherever it is |
| **Where a partner is** | Good. Two marks on the same ball |
| **Which planet this is** | Best of the three. Each seed is a different ball at a glance (see the second planet) |

- **It shows a ring turn.** In the sample, episode 2 ends at Bellgate, which is off the ring and on the far side, so the path there leaves the ring and goes over the edge. Neither other direction can show that.
- **It grows from something Orb already liked:** the small globe with its trail, from October's research prototype. The same picture small in a fight and large on the campaign screen would be one map to learn, not two.
- **Costs most.** UI rates a turning globe "moderate to hard": a small shader, a land picture from World or Rendering, and place positions on a ball. Labels are hand work. The far side needs either the second globe or turning with the shoulder buttons.

### C. The episode cards

Three cards, one for each episode of the arc, each with a slice of that episode's real skyline, its number, how it stands (aired, now, next time) and its five fights as five pips. Under them, the whole planet laid flat, with a numbered pin for each card.

| The player reads | How well |
| :--- | :--- |
| **Where the next fights are** | Weak. The cards say which fight you are on, not where the choices lie |
| **The route flown** | Good as a story (five pips, won or not), weak as a place |
| **Damage carried over** | Fair. A count on each card and marks on the flat map, which is small |
| **Where a partner is** | Weak. Two small marks on a small map |
| **Which planet this is** | Fair. The flat map is the whole planet, but the far north and south are cut off and a trail that crosses an edge breaks in two |
| **Where you are in the story** | Best of the three. This is the one that feels like a season |

- **Costs little** (cards and a flat picture; nothing turns), and it is closest to "an anime's episode list", which suits the main story when Orb writes it.
- **Its limit:** it is a story screen with a map on it, not a map. It answers "what happens next" better than "where".

## 4. What I'd pick, and why

**B as the campaign screen, with A as the view from the pause menu inside an episode.** I think that is what Orb asked for: the planet itself, different every campaign, with the story drawn on it. B is where you look between fights and see the whole arc. A is what you glance at in a fight to see which way to fly, and it is the same strip the game is played along. C's best idea, the episode's number and "next time", can live in the left-hand rows and the card beside the lit one without being the map.

If only one can be built for the alpha, **A is the safe one**: cheapest, truest to how the game plays, and UI has parts of it. **B is the one worth the extra work** if World or Rendering can supply the land picture.

Orb may see it differently, and any one of the three can carry the screen on its own.

## 5. How it would work with a controller

The same on all three: **the episodes are rows on the left, and the map on the right shows the lit one.** Up and down choose, A starts, B goes back. There is no pointer to steer round the map, which UI says is where controller menus usually go wrong. On B the shoulder buttons turn the planet. On A and C, Y shows the whole planet.

## 6. What is not solved

1. **Names.** Only nine places on one planet have names. Every campaign's planet needs names for the map to be readable, from Narrative's name rules, each screened by Legal. (For the EP: Narrative and Legal.)
2. **Label size.** Some labels in the sketches are 12 pixels tall at 1280 by 720. The menus' rule is nothing smaller than 14. Step 2 has to make them fit at that size, and show fewer if they don't.
3. **Homes.** The sketches give two fighters a home city by seed. Where each fighter's home is on a generated planet is Game Design's and World's to say.
4. **Where an episode starts.** The sample starts each one at the ring's own start. Game Design has not said whether it is the fighter's home or where the last episode ended.
5. **More rings.** World's files hold three rings a planet. A real route needs the ring after each turn, which World says it can supply on request.
6. **A second player's own cursor** on these screens is, by UI's count, the largest piece of new menu work on the list. The sketches assume one lit row that either player can move.
7. **Motion.** Nothing in the sketches moves. In the toy the globe will turn and the band will slide, eased, with no fades.
