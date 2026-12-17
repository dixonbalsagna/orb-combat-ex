# Campaign Toy

A prototype of the game's menus and campaign screen, kept outside the game like the character toy, so the screens can be tried and tested before the alpha build takes them. Made with AI assistance (Claude). Asked for by Orb on 10 December 2026.

**Open `index.html` by double-click.** Nothing to install, nothing from the internet, and it keeps nothing when it is closed. What to try is in `docs/ep/proposals/menus-campaign-try-this.md`.

## What the toy holds

| Screen | What it is for |
| :--- | :--- |
| The first card | Says what the toy is, before anything else is shown |
| Home | Continue (lit when a story is in progress), Campaign, Quick fight, Toy settings |
| Whose story, New story | One story for each fighter; a new story picks one of five planets |
| **The campaign screen** | The episodes as rows on the left; the map on the right. Orb's pick is the globe with an episode card for each episode |
| Flying | A stand-in for the game: you fly along the ring to your next fight |
| Choose a fight | The other way of choosing: the fights are rows, and you pick one on the map |
| The fight | A card with "I won" and "I lost". The toy has no fighting |
| Episode over | What changed, who is next, and the way on |
| Pause | The game's pause list, with the map beside it |
| Player two's card | A small card in their corner; player one's screen never stops |
| Set up the fight, Match over | A quick fight, start to finish |
| Toy settings, Card workshop | The toy's own switches, and twelve generated cards to argue about |

The dashed bar marked TOY at the top of the campaign screen switches three things without leaving it: the map (A the band, B the globe with cards, C cards over a flat map), how the next fight is chosen (you fly to it, or you pick it on the map), and what the episode cards picture.

## What is real and what is a sample

- **Real, from the game's generator:** the five planets (World's `docs/world/campaign-map-data/`), every city and town and its position, the peaks, and where each opening ring runs. The skyline, the ground and the places along any ring, wherever it turns, are read from World's fine map of each planet by World's own reader, which is copied into the page. They are within about 7 units of a match's own ground, where a fighter is 75 tall. The far line of hills on a card is the real ground either side of its place.
- **Real rules, in small:** a choice of next fight lies 322 to 806 columns along the ring, each way; the ring turns between about half the fights; the last fight is at a home city, and the ring turns to reach it.
- **A sample:** the story, who is whose rival, every fight's result, and what gets damaged.
- **Provisional, from Game Design's rulings of 10 December, and marked so in the toy:** one story for each fighter; player two joins as a guest who saves nothing; leaving an episode brings you back at the start of the fight you left; an episode starts where the last one ended.
- **Names are not final.** They are Narrative's samples (`docs/narrative/place-name-samples.md`). Only planet 7's nine canon names are settled. Legal's strikes (RL-386) are applied to the rest; a check against real town names is owed before anything public. The toy says so on every map.
- **Story length, provisional:** a side story runs one to four episodes (New story has a Length row; Toy settings has Story length). Rewards are looks in fixed slots that get showier deeper into a story, and a finale's promise is shown before you choose (Game Design's rulings of 10 December; the sums are in `tools/arc-rewards.mjs`). In the toy every length is open.
- **The three looks you pick from are tiles** (16 December, after a friend who designs screens read the toys): each tile has as many marks as its look is showy and the word under them, and the showiest, which the toy takes, has the bright edge. They show on New story for every length, and after a won fight wherever the left-hand column has room; where it has none, and in a small window, the sentence stays as it was.
- **No character art.** The posed figure on a card is a plain shape standing in for a fighter.

## The episode cards

Every card picture is built when it is drawn, from a short list of facts: the ground, the time of day, the weather, a town and its state, the kind of fight, lives, a partner, a fighter and a pose, or a route. Nothing is painted. The idea and the questions it raises are in `docs/ep/proposals/menus-campaign-episode-cards.md`.

## Files

| Path | What |
| :--- | :--- |
| `index.html` | The whole toy: the planets, the engine and the page, in one file |
| `check.mjs` | Checks the toy with no browser. `--shots <folder>` also writes a picture of each screen |
| `tools/embed-planets.mjs` | Puts World's planets, their fine maps, World's ring reader and Narrative's names into `index.html` (about 700 KB of the file) |
| `tools/arc-rewards.mjs` | The reward sums for stories of one to four episodes |
| `tools/time-tasks.mjs` | Counts the presses and screens a perfect run of each blind-test task costs |
| `stills/art-read/` | Before and after pictures for Art's read of the cards and globe |
| `stills/real-skylines/` | Before and after pictures of the flying screen and the card workshop, coarse map against fine map |
| `stills/friend-read/` | The episode-over screen and New story before and after the picks became tiles |
| `stills/flat-and-small/` | The flat map before and after Art's changes, one with a route crossing the edge, and the small-window layout at 800 by 600 and 640 by 480 |
| `tools/make-map-sketches.mjs`, `sketches/` | Step 1's three map sketches (their names are older placeholders) |

    node prototype/campaign-toy/tools/embed-planets.mjs
    node prototype/campaign-toy/check.mjs

Run the first after World's planet files or Narrative's names change, and the second after any change to the toy. The check plays a whole arc on every planet both ways of choosing, does the blind test's tasks, and fails on broken text or anything smaller than 14 px.

## The flat map and the small window

Two things from Art's read of the maps (`docs/art/campaign-maps-read.md`), both for people the globe does not suit.

- **The flat map is the game's own still view.** On the campaign screen X (M on the keyboard) swaps the globe for the flat map and back, and the buttons at the foot say so. It shows the whole planet pole to pole, so nothing is on a far side; it never turns and does not slide in. A route that leaves one edge is drawn to both edges with an arrow outside each. Every named or changed place and every next fight is labelled; a label with no room close by goes further out with a thin line back to its mark. Turning Reduce motion on says where the flat map is, and never switches the map for the player. The band (Map A) is still only in the TOY bar.
- **A window under three quarters of full size gets its own layout** (narrower than 960 or shorter than 540). Shrinking the whole screen would put 14-pixel letters at about 9, so the screen is laid out again at the window's own size: the rows on the left, one panel on the right, the buttons across the foot. The campaign screen is one large card, the other episodes as single lines, and a strip of the ring with only you and the next fights. No globe, no map, no place names on the strip. Letters stay at 14 pixels or more down to 640 by 480; below that the whole screen shrinks again.

## Accessibility's round (13 December)

From `docs/accessibility/campaign-toy-read.md`, with three points of Art's.

- **The map starts on Auto:** the globe, or the flat map while Reduce motion is on. A pick (X or M on the campaign screen, the TOY bar, or Toy settings) is kept and never changed for the player. `mapNow()` gives the map in use.
- **Under Reduce motion the small globe on the flying screen holds still** and moves in one step every 30 degrees.
- **City and town marks have a dark edge,** 10 pixels for a city and 8 for a town at full size.
- **The flat map's labels say "(damaged)" and "(fallen)",** and its legend has this episode's route, other episodes and the next fight. Legends flow onto as many rows as the letters need.
- **Letters are 14 real pixels in every window.** A full screen shrunk to between three quarters and full size draws its small letters bigger to make up for it (`fs()`), so small text grows by up to a third; values with no room beside their label go under it. In those windows the TOY bar keeps only the map switch. The check measures the size that reaches the window, not layout units. Some long strings are still cut with "…" at those sizes, and the check prints how many.
- **Small window:** the damaged and fallen places are named, the strip shows player two, and nothing talks of a button for a map that is not shown.
- **Art:** ice on the flat map is mixed 35 percent toward the sea colour; on a card wider than 320 a city's buildings are 6 to 9 percent of its width and overlap; the strip's marks have stems to the ground.

## Keys

| | Controller | Keyboard |
| :--- | :--- | :--- |
| Move, change a value | Stick or D-pad | Arrow keys, or W A S D |
| Select, back, pause | A, B, Start | Enter, Esc, P |
| Fly | Stick left and right | Left and right, or A and D |
| Turn the globe | LB, RB | Q, E |
| Swap the globe and the flat map | X | M |
| Toy: next fight, card picture | Y, Back | N, V |
| Player two joins | Any button on a second controller | 2, then J L to choose, I to fly in, K to leave |

## Rules the toy keeps

- One lit row, the screen's name at the top left, and the buttons for the device last used at the foot (the Rail).
- A meaning is a shape and a word, never a colour alone. A place is standing, damaged or fallen, and nothing counts people.
- Nothing fades or dissolves. Screens slide in, the lit bar slides, and the globe turns, all eased. Reduce motion makes them change at once.
- Nothing is smaller than 14 px at 1280 by 720.

## Not for a public page

The toy is not on the game's site, is not linked from it, and is not sent to anyone until Orb and Legal say so.
