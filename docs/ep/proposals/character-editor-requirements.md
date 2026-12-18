# The fighter editor in the game: requirements from the character preview

Orb's stand-in, 18 December 2026, for the EP, to brief to UI. **A proposal: nothing here is built, ruled or approved.** Made with AI assistance. Read, not run: the character preview as committed (`prototype/character-toy/`, sitting 11, 336986765), its README, the designer friend's fifteen points (`docs/ep/reviews/ux-friend-toys-triage-2026-12-16.md`), `character-toy-to-game.md`, `style-screen-alpha.md`, and ADR 0014.

**Why now.** On 17 December Orb asked for the preview to be built out "so we know what to do in the game's editor". This page is what the preview has shown working, written as requirements UI can build against. **Whether the editor is in the alpha or after is Orb's to say, and Orb hasn't.** The team's standing plan is after. Nothing below changes that plan; it makes the first screen ready to brief the day Orb answers.

Each requirement is marked:

- **Shown:** the preview does it today, and its check holds it.
- **New:** the preview can't show it (a flat drawing, a mouse, a browser), so the game's editor is the first place it exists.

## 1. The screen

| # | Requirement | Mark |
| ---: | :--- | :--- |
| 1.1 | **The fighter stands in the middle and never leaves the screen** while anything about them is being changed | Shown |
| 1.2 | **A part's controls open beside that part.** Six cards: hair, outfit and legs to the fighter's left; face, body, and stance and title to the right | Shown |
| 1.3 | **One card is open at a time.** Every other card is folded to one line that says what is chosen, in words, with a swatch beside a colour's name. What is chosen can be read without opening anything | Shown (84 states) |
| 1.4 | **A thin line joins each card to a point beside its part.** Beside, never on: nothing is drawn over the fighter. The point moves out past wide hair, and follows the fighter as a transformation makes them bigger. The open card's line is the bright one | Shown (72 line ends tried against 240 heads of hair) |
| 1.5 | **The row of transformation levels sits under the fighter:** base and each level as a small picture. Picking one makes it the level being dressed, opens the hair card on it, and the fighter in the middle shows that level | Shown |
| 1.6 | **A level not reached yet can still be designed.** Its small picture shows it and the card says it isn't reached | Shown |
| 1.7 | **One switch under the fighter moves the picture between the fighter and their beam and blast.** The move is short and eased, and a hard cut when the player has asked for less motion | Shown |
| 1.8 | **The figures and the build are a button away, not always on screen.** They open as a panel over one edge and close with one press | Shown |
| 1.9 | **A change shows on the fighter at once.** There is no Apply step, and a part swaps with a cut: no dissolve, no fade | Shown for the cut; New for a moving fighter |
| 1.10 | **The fighter can be turned round** to see the back of the hair and the outfit, and stands in their own stance when let go | New |
| 1.11 | **The fighter idles and their hair and aura move,** so a hair's motion and a level's glow are judged moving, not from a still | New |

## 2. Choosing

| # | Requirement | Mark |
| ---: | :--- | :--- |
| 2.1 | **Every choice is in sight.** A short list is a row of buttons with the chosen one lit. A range is a row of numbered steps, never a slider. A long list (ten or more) may fold | Shown |
| 2.2 | **A colour is a round swatch, and the chosen colour's name is written out.** Colour is never the only sign of anything | Shown |
| 2.3 | **A choice that doesn't apply is shown switched off with its reason,** not hidden (a parting on a style that has none) | Shown |
| 2.4 | **A locked choice shows a padlock and can still be pressed.** Pressing it says how it is earned and changes nothing | Shown |
| 2.5 | **Pressing a part of the fighter opens that part's card.** Nothing is changed by the press itself | Shown, with a mouse |
| 2.6 | **Roll a new look** is one press, and **one press takes it back.** The preview has the roll and not the undo; a roll that can't be undone throws away the player's work | New |
| 2.7 | **The player's mix is theirs.** No combination is refused (Orb, 1 December). The look the game itself never picks is a rule on presets, defaults and the random roll only | Shown |

## 3. A controller, first

The preview has only been used with a mouse. The game is played on a pad, so these are all New. They are my proposal for Controls and UI to correct.

| # | Requirement |
| ---: | :--- |
| 3.1 | **Everything on the screen is reached with a pad alone,** at the size a Steam Deck shows (1,280 by 800) and at 1,280 by 720 |
| 3.2 | **The left stick or D-pad moves between cards:** up and down along a column, left and right across the fighter to the other column. Focus is never lost and never lands on something off screen |
| 3.3 | **A opens the card in focus; B folds it,** and B on a folded screen leaves the editor after asking once if anything is unsaved |
| 3.4 | **Inside a card,** up and down move between rows, left and right change the row's choice, and the fighter shows each change as it is made |
| 3.5 | **The shoulder buttons change the level being dressed,** from any card, so the same row can be compared level by level without leaving it |
| 3.6 | **The triggers turn the fighter.** The right stick is left alone: Orb's rule that it is for attacks is about fights, but a player's thumb shouldn't have to learn a second meaning for it in a menu |
| 3.7 | **X switches the picture** between the fighter and the beam and blast; **Y rolls a new look,** and the on-screen hint beside Y becomes "Undo" straight after a roll |
| 3.8 | **The pad's hints are drawn along the bottom edge,** with the button's own picture, and change with what is in focus |
| 3.9 | **The mouse still works for everything,** press a part included, and a keyboard reaches everything a pad does |

## 4. What it saves, and where it lives

| # | Requirement | Mark |
| ---: | :--- | :--- |
| 4.1 | **One record for a made fighter:** a look, which is only ever drawn and never enters a match's hash, and a build, which is checked and bounded. It is the shape the preview already saves (`character-toy-to-game.md`) | Shown |
| 4.2 | **The first version of the editor changes the look only.** The build (moves, size, grabs, finishers) stays after the alpha whatever Orb answers | Standing plan |
| 4.3 | **What is earned sits in the campaign's save, never in the fighter.** In a quick fight everything is open ("All unlocked for alpha", Orb, 28 November) | Shown for the split |
| 4.4 | **A fighter can be sent to a friend as a file** and opened by them | Shown |
| 4.5 | **A name:** a title picked from a screened list is safe everywhere. A typed name is shown on the player's own PC only until Legal has ruled on typed text reaching another player's screen | New |
| 4.6 | **The editor is reached from the main menu and from Set up the match,** and returns to where it was opened from | New |

## 5. Rules it inherits

- Nothing drawn over a fighter as a marker; no dissolves, fades or blur; every camera move eases.
- Reduce flashing governs the aura, the beam and the blast in the preview picture as it does in a fight.
- Text no smaller than the game's own floor; every state told by more than colour.
- New words go to Legal before they are shown. New pieces of a look (a hair shape, an outfit) are screened by Legal as whole looks only where the game itself picks them.
- The four made fighters are untouched: they are the same record with nothing changed.

## 6. What can be built on what exists today, and what can't

| Stage | What | Waits on |
| :--- | :--- | :--- |
| **A** | **The frame, with one card: energy.** The fighter in the middle, the level row under them, the picture switch, the panel behind a button, and the pad rules of section 3, with the aura, beam and blast recipe as the only card. This is the Style screen (`style-screen-alpha.md`) drawn in this layout, on the look data already landed behind its switch | Orb's word that the glow is a keeper, asked since 9 December |
| **B** | **Hair by level,** on one fighter first | Art's and Animation's first hair pieces; Orb's word on whether a transformation changes the body |
| **C** | **Face, outfit, legs, body, stance and title** | Art's pieces for each; none exist. The four fighters are drawn whole today |
| **D** | **The build** | After the alpha |

Stage A is the only one that needs no new art. If Orb wants an editor in the alpha, I think stage A is what "in the alpha" can honestly mean, with B following if the hair pieces arrive.

## 7. Open, and whose it is

| Question | Whose |
| :--- | :--- |
| In the alpha, or after? | Orb. One question, once the preview has been tried |
| The pad layout in section 3, the triggers turning the fighter above all | Controls, with UI |
| Does the layout hold at 1,280 by 720 with the game's text sizes? The preview folds to one column under 1,100 pixels of its own, smaller, text | UI. I'd want two columns of cards kept at that size, with fewer rows in sight, before falling back to one column |
| Where the lines end on a fighter drawn by the game, who moves | Rendering and Animation: a point outside the fighter's outline for each part, each frame |
| Typed names | Legal |
| How many made fighters a player keeps | Game Design. I'd start at eight |
| Player two's fighter | Game Design's provisional ruling of 10 December is that a guest saves nothing in a campaign. Whether a guest may pick one of player one's made fighters in a quick fight is open |

## 8. What the preview has not tried

A controller, a touch screen, Firefox and Safari, a fighter that moves, and a fighter seen from behind. Orb has not yet said whether the fighter-in-the-middle layout is right: it was built from a sketch Orb looked at on 17 December and asked to have built, and it is in their homework to try.
