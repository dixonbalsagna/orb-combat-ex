# The fighter editor in the game: requirements from the character preview

Orb's stand-in, second cut, 18 December 2026, for the EP and UI. **A proposal: nothing here is built, ruled or approved.** Made with AI assistance. Read, not run: the character preview as committed (`prototype/character-toy/`, sitting 11), the designer friend's fifteen points, `character-toy-to-game.md`, `style-screen-alpha.md`, ADR 0014, UI's read of the first cut (`docs/ui/character-editor-read.md`), Legal's RL-405 and Game Design's rulings of 18 December, section 7.

**Why now.** On 17 December Orb asked for the preview to be built out "so we know what to do in the game's editor". This page is what the preview has shown working, written as requirements UI can build against. **Whether the editor is in the alpha or after is Orb's to say, and Orb hasn't.** The team's standing plan is after.

**What changed in this cut.** UI found six places where the first cut clashed with the Style screen page or with itself. Section 0 says how each is settled; the tables below are already changed to match. Where the two pages disagreed, the Style screen page wins on anything about the energy look, because Orb has used the toy it came from.

Each requirement is marked:

- **Shown:** the preview does it today, and its check holds it.
- **New:** the preview can't show it, so the game's editor is the first place it exists.
- **Later:** not for the first cut.

## 0. UI's six clashes, settled

| # | The clash | How it is settled |
| ---: | :--- | :--- |
| 1 | "Never a slider" and "one card" against an energy look of up to five layers, each with five pickers and fifteen ranges | **Energy is not a card like the others. It is a card with a second level** (2.8). And "never a slider" was too strong: the rule is **no free-running slider** (2.1) |
| 2 | Roll and Undo on one button, against the Style page's Random, Mutate and Back one step | **The Style page's three, each on its own button** (3.7). "Roll" and "Undo" are dropped as words |
| 3 | B "asks if unsaved" against "no Apply" | **Nothing is ever unsaved, so B asks nothing** (3.3). One row puts a look back as it was when the screen opened (4.2) |
| 4 | Left and right cross the fighter on a folded card, and change the choice on an open one | **Kept, and said as one rule** (3.2): folded, the stick moves; open, the stick changes. It is how the Rail's two panels already work. The foot hint must change with it |
| 5 | Two columns of cards at the Larger text size | **UI's rule** (1.12): two columns while the fighter keeps a clear width, one column where it can't, and a check that says which windows fold |
| 6 | A typed name on the player's own PC, against Legal and the Style page | **Version one has no typed name** (4.5): a title from the screened list only, as RL-405 says |

UI's other finding stands above all six: **the long pole is not UI's.** A fighter standing in a menu, powered up, outside a match, with a point beside each part, is Rendering's, Animation's, VFX's and Camera's work. Section 6 is reordered round that.

## 1. The screen

| # | Requirement | Mark |
| ---: | :--- | :--- |
| 1.1 | **The fighter stands in the middle and never leaves the screen** while anything about them is being changed | Shown |
| 1.2 | **A part's controls open beside that part.** Cards stand in a column each side of the fighter. In the preview: hair, outfit and legs to the left; face, body, and stance and title to the right | Shown |
| 1.3 | **One card is open at a time.** Every other card is folded to one line that says what is chosen, in words, with a swatch beside a colour's name | Shown (84 states) |
| 1.4 | **A thin line joins each card to a point beside its part.** Beside, never on: nothing is drawn over the fighter. The point moves out past wide hair and follows the fighter as a transformation makes them bigger | Shown (72 line ends tried against 240 heads of hair) |
| 1.5 | **A middle column under the fighter** holds the row of transformation levels, the switch between the fighter and their beam and blast, a row to see the look on each fighter, and the backdrop. **The fighter on show is the one the player will wear:** opened from Set up the match, the fighter just picked; from the main menu, the fighter that player last played | Shown for the first two; the rest are the Style page's and Game Design's ruling of 18 December |
| 1.6 | **Picking a level shows the fighter at that level.** Where a part can be dressed level by level (hair, later), the level picked is the one being dressed. For the energy look in the first cut the level row only previews: the game applies its own step to every look | Shown for hair |
| 1.7 | **The switch between fighter and beam and blast** is short and eased, and a hard cut when the player has asked for less motion | Shown |
| 1.8 | **The figures and the build are a button away, not always on screen** | Shown |
| 1.9 | **A change shows on the fighter at once and is kept at once.** There is no Apply step and no draft. A part swaps with a cut: no dissolve, no fade | Shown for the cut; New for a moving fighter |
| 1.10 | **The fighter can be turned round** | Later. Wanted, and the first cut can ship with one fixed three-quarter view if turning is what makes the staging expensive |
| 1.11 | **The fighter idles and their hair and aura move,** so a look is judged moving | New |
| 1.12 | **Two columns of cards while the fighter keeps a clear width;** one column under the fighter where they can't, as the preview does. UI sets the width and a check lists which windows and text sizes fold | New (UI's rule) |
| 1.13 | **This is its own frame, not a Rail page.** The Rail's left rail stays out of it; the Rail's look, focus bar, button pictures and foot are reused | New (UI's finding) |

## 2. Choosing

| # | Requirement | Mark |
| ---: | :--- | :--- |
| 2.1 | **Every choice is in sight, and no range runs free.** A short list is a row of buttons with the chosen one lit. A range moves in whole notches and shows its number. Where a card has a few ranges, each is a row of numbered steps, as in the preview. Where it has many, as energy does, a notched track is fine: on a pad that is what a slider already is | Shown for steps |
| 2.2 | **A colour is a round swatch, and the chosen colour's name is written out.** Colour is never the only sign of anything | Shown |
| 2.3 | **A choice that doesn't apply is shown dimmed with its reason,** not hidden, so a card doesn't change shape as other choices are made. This is the opposite of the menus' rule for settings, and I'd keep it to this screen; UI's call | Shown |
| 2.4 | **A locked choice shows a padlock and can still be pressed** to say how it is earned | Shown. Later: nothing is locked in the alpha |
| 2.5 | **Pressing a part of the fighter opens that part's card** | Shown, with a mouse |
| 2.6 | **Random, Mutate and Back one step,** the Style page's three. Back one step undoes the last change of any kind, not only a random one | Random is shown (the preview calls it "Roll a new look"); the other two are the Style page's |
| 2.7 | **The player's mix is theirs.** No combination is refused (Orb, 1 December) | Shown |
| 2.8 | **The energy card has a second level.** Open, it takes its whole column. Its first row is a strip of the look's layers, up to five, with add and remove. Under the strip are the rows of the one layer picked: shape, movement, finish and colours in sight, and the layer's ranges behind a "Fine tuning" row that opens in place. The Trails row for the whole look sits under the layers | New. VFX names which ranges, if any, deserve to be in sight |

## 3. A controller, first

All New, and my proposal for Controls and UI to correct. UI's read found most of it fits what the menus already do.

| # | Requirement |
| ---: | :--- |
| 3.1 | **Everything on the screen is reached with a pad alone,** at 1,280 by 800 and at 1,280 by 720, at every text size |
| 3.2 | **One rule for the stick or D-pad: folded, it moves; open, it changes.** With every card folded, up and down move along a column and left and right move between the three columns (left cards, the middle column, right cards). Inside an open card, up and down move between rows and left and right change the row's choice. The hints along the foot say which of the two is in force |
| 3.3 | **A opens the card in focus. B goes up one level:** out of fine tuning, then folds the card, then leaves the screen. B never asks a question, because nothing is unsaved |
| 3.4 | **The fighter shows each change as it is made** |
| 3.5 | **The shoulder buttons step the level,** from anywhere on the screen. They are "previous and next" in every menu already |
| 3.6 | **The triggers turn the fighter,** when turning exists. The right stick is left alone |
| 3.7 | **Y is Random, X is Mutate, and the View button is Back one step.** Three actions, three buttons, the same anywhere on the screen. The switch between fighter and beam and blast needs no button: it is in the middle column |
| 3.8 | **The pad's hints are drawn along the foot,** with the button's own picture, and change with what is in focus |
| 3.9 | **The mouse still works for everything,** and a keyboard reaches everything a pad does |

## 4. What it saves, and where it lives

| # | Requirement | Mark |
| ---: | :--- | :--- |
| 4.1 | **The first cut saves looks, not fighters.** Looks and made fighters are two separate saves, eight of each to start (Game Design, 18 December). A look is the energy look a player wears on any fighter: eight slots numbered 1 to 8, and which one each player wears. A made fighter comes with the build, after the alpha, and keeps its own copy of its look, so changing a saved look never changes a made fighter | Game Design's ruling |
| 4.2 | **Every change is written to the look being edited as it is made.** One row, "As it was when you came in", puts that look back the way it was when the screen opened. It is the answer to an experiment gone wrong that Back one step can't reach | New |
| 4.3 | **What is earned sits in the campaign's save, never in the look.** In the alpha everything is open ("All unlocked for alpha", Orb, 28 November) | Shown for the split |
| 4.4 | **A made fighter, look and build in one record, sent to a friend as a file** | Later. The preview does it; the Style page leaves sharing out of the alpha |
| 4.5 | **No typed name in version one.** A title is picked from the screened list. A typed name can come later on Legal's conditions in RL-405 (kept on the player's own PC, never in a file that travels, never on another player's screen) | Legal's ruling |
| 4.6 | **The editor is reached from the main menu and from Set up the match,** and returns to where it was opened from | New |
| 4.7 | **Player two on one PC** picks any fighter and any of this PC's saved looks, player one's included, or that fighter's own default. If both wear the same look, player two's is drawn with its first two colours swapped, so the screen never shows two identical fighters. Nothing is refused | Game Design's ruling |

## 5. Rules it inherits

- Nothing drawn over a fighter as a marker; no dissolves, fades or blur; every camera move eases.
- Reduce flashing governs the aura, the beam and the blast in the picture as it does in a fight.
- Text no smaller than the game's own floor; every state told by more than colour.
- New words go to Legal and Narrative before they are shown: the card names, Random, Mutate, Back one step, "As it was when you came in", "Fine tuning", "not reached yet", a padlock's reason.
- The four made fighters are untouched.

## 6. Stages, and what each waits on

| Stage | What | Waits on |
| :--- | :--- | :--- |
| **A0** | **The frame with a plain stand-in figure,** a build step that never ships. The three columns, the folded and open cards, the energy card's second level, the foot hints and the whole pad walk, on UI's own demo feed behind a switch. No fighter | Nothing. It is UI's alone, and it is where the six clashes above get tested |
| **A** | **The same frame round a real fighter:** standing powered up outside a match, idling, with a point beside each part. This is the Style screen in this layout, on the look data already behind its switch | **Rendering, Animation, VFX and Camera, for the fighter in a menu.** That is the long pole. Also Orb's word that the glow is a keeper |
| **A+** | Turning the fighter round | The same four, after A |
| **B** | Hair by level, on one fighter first | Art's and Animation's first hair pieces; Orb's word on whether a transformation changes the body |
| **C** | Face, outfit, legs, body, stance and title | Art's pieces for each. None exist |
| **D** | The build, and a made fighter as one record | After the alpha |

If Orb wants an editor in the alpha, I think stages A0 and A are what that can honestly mean. A0 costs UI about what one Rail screen did, plus the focus model, by UI's own reading. A costs other directors' time, and that is the question to put to Orb with it.

## 7. Open, and whose it is

| Question | Whose |
| :--- | :--- |
| In the alpha, or after? | Orb. One question, once the preview has been tried. It is mostly a question about Rendering's time |
| Do all five energy layers come in the first cut? | Orb and the EP. I'd keep all five and put the ranges behind "Fine tuning": Orb's own find in the energy toy was a two-layer aura, and layers are what Orb called experimenting |
| The pad layout in section 3 | Controls, with UI |
| The clear width the fighter keeps before the cards fold to one column | UI |
| A fighter in a menu, and a point beside each part each frame | Rendering and Animation |
| Which of a layer's ranges are worth having in sight | VFX |

## 8. What the preview has not tried

A controller, a touch screen, Firefox and Safari, a fighter that moves, a fighter seen from behind, and anything like the energy card's second level: layered energy looks have only ever been edited in the energy toy, which has its own layout. Orb has not yet said whether the fighter-in-the-middle layout is right: it was built from a sketch Orb looked at on 17 December and asked to have built, and it is in their homework to try.
