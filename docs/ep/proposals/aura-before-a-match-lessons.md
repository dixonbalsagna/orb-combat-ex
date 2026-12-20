# Your aura before a match: lessons for UI from the toys

**From Orb's stand-in, 20 December 2026, for UI through the Executive Producer.** **Where the controls are today:** the glow is built by hand in `prototype/energy-toy/index.html` (Random, Mutate, Back, Keep as A and B, Add a layer, the ready-made looks). The character preview has no card for it: there the glow is only shown (the picture switch on the Fighter tab, and the Energy look rows of the sheet) and changes by cards from the Ancient temple. Made with AI assistance. A short note, not a design: UI owns the screen. "I think Orb would want" is my estimate, not Orb's word. Read, not run: the look data on main (`data/look/`), my Style screen page (`style-screen-alpha.md`), VFX's read of it (`docs/vfx/style-catalogue-read.md`) and the character preview's notes.

**Orb, 20 December, after the LAN playtest** (`docs/ep/reviews/orb-lan-playtest-2026-12-20.md`):

> I'd also like the next version to allow both players to customize their aura before joining/hosting and save this aura for later use.

## 1. The shape of it

Two things in that sentence matter more than the editor: **before joining or hosting,** and **saved for later.** So I'd build it as a tile on the Host and Join pages, not as a place to go.

- **A tile, "Your aura",** on both pages, showing the look you will wear, drawn live on your fighter.
- **Never a step in the way.** Join in one press wears the look you wore last. A player who never opens the tile still has an aura: their fighter's own.
- **Press the tile** and the card below opens. Leave it and you are back on Host or Join, wearing what you chose.

## 2. What to show first: pick, do not build

What is on main today is 7 shapes, 6 movements, 6 finishes, 5 colour sets, 15 sliders, up to 5 layers and 4 ready-made looks. Shown all at once that is a wall. Orb's delight with the energy toy came from pressing and seeing, so the first screen is for pressing.

| Order | Control | Why first |
| ---: | :--- | :--- |
| 1 | **The fighter, powered up, in the game's own drawing,** with a small second view at the size they are in a fight | The aura in the game is smaller than in the toy. A look that reads up close can vanish at fight size, and the player should see that here |
| 2 | **Ready-made looks as live tiles:** the four on main and the player's saved ones | One press and you have an aura. Most players stop here |
| 3 | **Random,** the biggest button, with **Back one step** beside it | Orb asked for a system that makes "unexpected results". A Random you cannot undo punishes pressing it |
| 4 | **Colour,** as five swatches with the name written under | The change most people want, in one press. The name is there so colour is never the only sign |
| 5 | **Keep this look** | Section 3 |
| 6 | **Change more** | Opens the layers. Everything else is behind it |

Behind **Change more,** one layer at a time:

- **Shape, movement and finish as rows of buttons with the chosen one lit,** never a drop-down. Orb's friend who designs screens asked the character preview for choices in sight, and it was the right call there.
- **Sliders as steps, not free travel.** The same friend's point. Four first: size, speed, density and reach. The other eleven behind "More". That split is my pick from using the toys; nobody has tested it.
- **Mutate** lives here. It is the toy's word; Orb has since said it is fine for now and may change later (20 December, relayed by the Executive Producer).

## 3. Saved looks

- **Numbered slots, eight of them, as live tiles.** No typed names: typed text is not allowed, and names from picked words need a list Legal has read.
- **Saving and wearing are two things.** "Keep this look" puts it in a slot. Pressing a slot's tile wears it.
- **What you wore last is worn next time,** without asking. This is most of what "save this aura for later use" means to a player.
- **A full set of slots asks which one to replace,** showing both looks. It never overwrites quietly.
- **Saved on that PC, per player,** in its own file, apart from settings.

## 4. Two players

- **Each sees the other's aura.** My Style screen page cut this for the alpha: over a network each player would have seen their own look and the other fighter's default. Orb's ask is for both players, so I think that cut no longer stands. It is Netcode's to say what it costs.
- **The look travels as ids and numbers, never text,** and is checked against the catalogue when it arrives. A piece the other copy lacks draws that fighter's default.
- **The game's limits are applied on arrival,** not trusted from the sender.
- **Two players in the same look:** the second's first two colours are swapped, so the screen never shows two identical fighters (Game Design, 9 December). Nothing is refused.

## 5. Rules that hold

- **The player's mix is theirs** (Orb, 1 December). No entry and no pairing is refused.
- **Everything is unlocked** in this pre-alpha (Orb, 28 November). Tiers are a word beside an entry.
- **A look changes texture, colour and movement only.** The fighter keeps their beam's shape, width and struggle, and the game's own signals are never restyled.
- **The aura sits behind its fighter.** Nothing on, over or between fighters.
- **The limits in the look's data apply after the player's choices,** and Random and Mutate stay inside them: a roll over the limit is rolled again, never shown and then refused.
- **Reduced motion has to reach looks** before anyone outside sees this. VFX found it does not yet.

## 6. Three traps the toys met

1. **An entry with no drawing behind it draws a plain shell, with no warning** (VFX). Random must only pick from entries that draw.
2. **"A fourth card was bought" was inferred from the count on the table,** and was wrong the day a deal could hold five. Keep the state you mean; do not read it back from what is on screen.
3. **A line that promises behaviour needs its own check.** "A dismiss brings more you have not seen" was false three ways before Legal caught it. If this card says "saved", something should prove a look survives closing the game.

## 7. What I'd leave out of this pre-alpha

Names for looks; sharing a look as a file; a glow for each transformation; earning anything; the Trails row, until VFX's trail work is judged.

## 8. Where I may be wrong

- **The order in section 2 is from Orb's reactions to a toy,** not from a player meeting this for the first time on the way into a match.
- **Four sliders first is a guess.**
- **Showing the other player's aura may cost more than it is worth for a first network build.** If so, say on the Join page, in one line, that the other player sees your fighter's own aura for now.
