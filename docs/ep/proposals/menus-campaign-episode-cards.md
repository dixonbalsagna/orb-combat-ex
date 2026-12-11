# Episode cards on the globe: a workshop page

**From Orb's stand-in, 10 December 2026.** Made with AI assistance. Step 2 of the menus-and-campaign prototype. Everything here can be tried in the toy: open `prototype/campaign-toy/index.html`, then Toy settings, then **Card workshop**.

**Orb, 10 December, on seeing the three map sketches:** "I like the idea of the globe for the campaign map, lets find a way to work in the episode cards in some way, instead of a broad slice of the landscape it could be a generic image of the scenery where the fighters will begin the match, or an image of a significant character making some pose, or any number of other images. lets workshop this a little more, make sure the cards can be procedurally generated so many different types of information could potentially be conveyed graphically."

## 1. What the toy does with that

**The campaign screen is now the globe with three episode cards down its right side.** The globe is the place: the planet, the routes, the damage, your partner. The cards are the story: one for each episode of the arc, lit when its row is lit.

**Each card is a picture, a line of words and five small dots.**
- The picture is built when it is drawn, from a few facts the campaign already knows. Nothing is painted.
- Under it: the episode's number, how it stands (aired, now, next time), its title, and its five fights as dots.

**The picture changes as you play.** When you choose your next fight on the map, the card for the episode you are in shows the place the lit fight begins, with the kind of fight in its corner. Light the other fight and the picture changes with it.

## 2. A card is a recipe

A card is a short list of facts, and a generator that turns the facts into a picture. The same generator draws every card on every planet. A new kind of card is a new list, not a new painting.

| The fact | How the picture says it | In the toy now |
| :--- | :--- | :--- |
| Which ground the place stands on (fifteen kinds, from the planet) | The land itself: trees, dunes, peaks with snow, reeds and water, ice blocks, a cone with a plume | Yes |
| Time of day | Three flat bands of sky, a sun or a moon, stars at night | Yes |
| Weather | Rain as slanted strokes, snow as dots, standing still | Yes |
| A city or a town at the place | A skyline or a row of roofs | Yes |
| Its landmark | A tower with a clock face (Bellgate's Clock Tower) | Yes |
| Standing, damaged or fallen | Whole roofs; broken roofs and still smoke; outlines only | Yes |
| Which kind of fight | A word in the corner (Duel, Two on one, Pursuit) | Yes |
| Lives left | Three dots, filled or hollow | Yes |
| A partner is with you | A diamond beside the lives, or a second figure | Yes |
| Who is waiting | A plain posed figure and the fighter's name | Yes, as a stand-in |
| The mood of the meeting | The pose: arms crossed, a raised fist, a pointed finger, a ready stance | Yes |
| The way the episode went | A small drawing of its stops, each in its state | Yes |
| The episode was lost | A "To be continued" tab across the corner | Yes |
| What you earned | Small shapes along the foot: a form, an ability, a keepsake | Not yet |
| How dangerous it is | The sky's colour and the number of marks along the top | Not yet |
| Main story or side story | The card's frame: a plain edge, or a numbered broadcast edge | Not yet |

**Four kinds are in the toy, and a rule that picks between them.** The switch is "Card" in the toy's bar at the top (V on the keyboard, the Back button on a controller).

| Kind | Shows | Auto picks it for |
| :--- | :--- | :--- |
| **The scenery** | The place a fight begins: its ground, sky, weather and any town | The episode you are in |
| **A character** | Who is waiting, as a posed figure | The episode still to come |
| **What changed** | The place hit hardest, in the state it was left in | An episode that has aired |
| **The route** | The way the episode went | An aired episode where every place still stands |

## 3. About the character on a card

The toy's figure is a plain stand-in: a head, a body and limbs in one of four poses, in black against a coloured ground. It is not any fighter's design, and the toy shows no character art.

In the game the figure should be the fighter. A fighter you made is already a set of facts (body, hair, aura, stance), so the same idea holds: the card asks for "this fighter, in this pose" and the game draws them. That needs a posed drawing of a fighter at card size, which is Rendering's and Animation's work and is not in this prototype.

## 4. What Orb hasn't asked for, and I would

1. **The card for a finished episode is a keepsake.** Each one is unique to your story: your planet, the place you wrecked, the hour it happened. I'd keep every aired card in an album and let players show them. Orb liked keepsakes "for bragging rights", and these cost nothing extra to make.
2. **"Previously on."** When you open a story after days away, the first thing shown is the last aired card. One picture says where you were and what you did.
3. **The card is the title card.** When an episode starts, its card fills the screen for a moment, then the fight begins. One picture does both jobs.
4. **The same card, small, on the pause screen**, so "where am I in this story" is one glance.

## 5. Questions for Orb, one at a time

1. **What should the card for the episode you are in show first: the place your next fight begins, or the fighter who is waiting?** I'd say the place, with the kind of fight in the corner, and keep the character for "next time".
2. **Should your own fighter ever be on a card,** or only the ones you face? I'd put yours on the card of an episode you won.
3. **One card for each episode, or one for each fight?** I'd keep one for each episode: five small cards for five fights is a lot to read, and the five dots already say it.
4. **Do you want aired cards kept as an album?**

## 6. What it would take in the game

- **The scenery, the route and the marks** are flat shapes drawn in code, like the icons the menus already draw. UI can build them. They need Art's eye on colours and shapes before they are final.
- **The character** needs a posed fighter drawn at card size. Until that exists, the card for "next time" can be the villain's home with the name on it.
- **Names** on cards come from Narrative's name rules, and none is final until Legal has screened it.
- **Nothing on a card moves.** Smoke, rain and stars stand still. A card slides in and out with its screen and never fades.
