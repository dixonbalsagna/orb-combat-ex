# The designer friend's fifteen points, sorted, and what was built (16 December 2026)

From Orb's stand-in, for the Executive Producer and for Orb. The friend's own words are in `ux-friend-toys-2026-12-16.md`, beside this file. This page sorts his fifteen points into three piles, says what was built the same evening, and lists what waits for Orb.

One finding first: all fifteen points are about the character toy. The map with the "F" above "Fight" is that toy's own Campaign tab. The campaign toy (the globe with episode cards) already shows pictures of places on its cards and has no letters, so his last two points back the direction Orb picked there.

## The sorting

| # | His point | Pile | What happened |
| :--- | :--- | :--- | :--- |
| 1 | Is this the whole game, or only the editor? | Orb's taste | Goes with the name (13). The first-screen card already says it is a prototype of the fighter maker; the name on top of it does not |
| 2 | Drag to turn the fighter round | Later, in the game | The toy's fighter is a flat drawing, so there is nothing to turn. This belongs in the game's own editor, where the fighter is the game's own model |
| 3 | Sliders with two or three values feel broken | Built | Every hair slider is a row of numbered steps |
| 4 | With "No parting", switch the parting control off | Built | A style with no parting to choose shows the row switched off, with the reason. No other control depends on the parting |
| 5 | Colour swatches | Built | Every colour is a round swatch: hair, highlight, eyes, skin tone, both outfit colours, a level's colour. The chosen colour's name is written beside it |
| 6 | The fighter in the middle with controls round it, or click a body part | Half built, half Orb's taste | Built: click the hair, face, top or legs to go to that part's controls. Not built: the new layout with the fighter in the middle |
| 7 | The fighter scrolls out of view | Built | On the Fighter tab the fighter is pinned while the controls scroll under it |
| 8 | Pictures on "Try a place" | Built | Each of the three cards has a picture of its hall |
| 9 | Tabs that look like buttons | Built | Campaign, Fighter and Moves are drawn as tabs and behave as tabs, arrow keys included |
| 10 | Simpler silhouettes on Moves | Orb's taste | Built as a switch, "Plain figures", off unless ticked. The fighter in its own look stays the default |
| 11 | Moves as a list down the left, a play mark on each | Built | The list stands beside the stage |
| 12 | Offers you can read at a glance | Built | Each card opens with a row: the sign of the part it changes, one big sign and one word for the kind of change, and what it does to the budget |
| 13 | "Character Preview" for the name | Orb's taste | Not changed. The first-screen card is Legal's text word for word, so a new name needs Orb's yes and then Legal's |
| 14 | A picture of each place on the map | Built | Each stop on the map has a small picture: the hall for a hall, the district's scenery for a fight, with a plain figure standing in it for the rival and the boss |
| 15 | The letter above each place is noise | Built | The letters are gone from the map. A stop that was played carries a tick or a cross at its corner. The table under the map keeps its letters, with their key |

In the campaign toy one thing changed, from point 12: the three looks you pick from after a won fight, and the three a story's last fights promise on New story, are drawn as three tiles. Each tile has as many marks as its look is showy and the word under them. Where the left-hand column has no room, and in a small window, the sentence stays as it was.

## Try it

Open `prototype/character-toy/index.html` in Chrome and press "Got it, open the toy".

1. **Campaign tab.** Look at the map. Each stop is a picture. Point at one to read what it gives.
2. **Fighter tab.** Scroll down: the fighter stays put. Click the fighter's legs: the Legs row lights up. Pick a hair colour by its swatch. Choose the Spiked style and look at Parting.
3. **Bottom of the Fighter tab.** Press one of the three places. Each card that comes up starts with a row you can read without reading the card.
4. **Moves tab.** Press a move in the list. Then tick "Plain figures" and press it again.

Pictures of each of these are in the toy's `img/` folder, numbered 100 to 110. That folder is not committed, because the pictures show the fighter.

## Three things for Orb's eye

1. **The name.** Keep "Character Toy", or take the friend's "Character Preview", or something else that says what it is? I think Orb would want a name that says it is a look at the fighter maker and not the game. Whatever Orb picks then goes to Legal, because the first-screen card carries the name.
2. **The figures on Moves.** The fighter in its own look, as now, or plain figures? Both are in the toy to compare. I'd keep the look as the default: the figure wearing what you made is the point of the tab.
3. **The fighter in the middle.** The friend's bigger idea is a screen with the fighter in the centre and each control beside the part it changes. That is a design for the game's own editor more than for this toy. I'd draw one sketch for Orb to react to before anyone builds it.

## For the builders

- **Nothing in the engine or the data changed.** The three blocks (catalogue, toy data, engine) are the same text as before, and so is the first-screen card. The same seed and the same clicks deal what they dealt before.
- **Checks.** `node prototype/character-toy/check.mjs`: all pass, with a new section for this sitting. Each new row was shown to fail on a page broken for it: 27 breaks, 27 caught, and the section fails on the build before. `node prototype/campaign-toy/check.mjs`: all pass, with a new section 4c that fails on the build before.
- **In a browser.** Eleven captures of the character toy at 1280 by 900 and one at 1000 by 800, through the team's guarded launcher. The page fetched nothing (0 resources), kept nothing in the browser, and raised no error. Only Chrome has run it, as before.
- **Rules kept.** No public link. AI disclosure where it was. No fighter stills committed. The place pictures are the toy's own, drawn in code from flat shapes; nothing was downloaded. No network, no browser storage.
- **New words on the page, for Legal's list.** On cards: New, Swap, Change, Re-roll, Lean, Lock, Never, Allowed, Bigger, Mutation, Look, Perk, Level up, Two changes; Budget +1, Budget −1, Budget ±0, Look only. On the Fighter tab: "Click the hair, face, top or legs to change them"; "Spiked hair has no parting to choose." On Moves: "Plain figures"; "Press a move to see it acted out." (the word "below" taken out). In How to play: the rival is "named on the map", where it said "R on the map". Read out to a screen reader only: "locked" after a locked choice's name. Ten new small drawings of places (seven districts, three halls) and one plain standing figure.
- **Left as it was.** The appearance title is still a drop-down (ten titles). The table under the map still uses the letters F, R, D, T, L and B, with its key. The district's small shape still sits at each stop's corner, because the key under the map explains the districts by those shapes.
- **Known rough edges.** A click on the fighter is read by height and width, not by the drawing, so a long coat's skirt counts as legs. Two fights in one district share a picture. With the fighter pinned, a short window leaves less room for the controls.
