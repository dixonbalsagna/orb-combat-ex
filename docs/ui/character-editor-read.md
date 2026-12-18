# The character editor's requirements, read against the Style screen and the menus (UI & UX, 2026-12-18)

Owner: UI & UX. **Read and plan only. Nothing is built, and nothing here is ruled.** Read: `docs/ep/proposals/character-editor-requirements.md` (the stand-in's page, from the character preview), `style-screen-alpha.md`, the code in `ui/` and `docs/ui/menus-rail.md`.

**The short answer.** The Style screen does not exist in `ui/`: it is paper (the stand-in's page, and VFX's look data behind the `look_profiles` switch, which is off on main). So most rows are "true" only of the paper, not of the game. What the menus already give stage A is the pad rules, the foot hints, the Rail's look and the reduced-motion and text-size rules. What they don't give is the layout (a fighter in the middle with cards either side), the fighter on screen in a menu, and the turning.

## 1. Which rows are already true

| Row | State today |
| :--- | :--- |
| 1.1 to 1.7, 1.10, 1.11 (fighter in the middle, cards beside the parts, lines, level row, picture switch, turning, idling) | **Not true of anything.** The Rail's frame is a rail on the left and detail on the right; no menu has a live fighter, a 2D focus map or lines to parts |
| 1.3 (one card open, the rest folded to a line that says what is chosen) | **Half true.** Settings rows already say the chosen value in words beside the label, and the Rail's lit choice is a bar with a notch (a shape, not only a colour). No folding card exists |
| 1.8 (figures behind a button) | **True in kind:** How to play and the Rail's cards open and close with one press |
| 1.9 (a change shows at once, no Apply) | **True of Settings** (a choice applies as it is made, no Apply row). A moving fighter is New |
| 2.1 (every choice in sight, steps not sliders) | **Half.** Short lists are in sight on the Rail (a pill row, the chosen one filled). A Settings row cycles one value and shows one. `style-screen-alpha.md` has 15 sliders per layer: see section 3 |
| 2.2 (round swatch plus the colour's name) | **Not true.** Colour words exist (colour-vision mode); no swatch widget |
| 2.3, 2.4 (off with its reason; a locked choice you can press) | **Not true; the menus do the opposite for 2.3** (a setting that would do nothing is not listed, G20). A "dimmed and marked Soon" row has existed (touch_full, remap) and is the nearest pattern. Nothing is locked in the alpha ("All unlocked") |
| 2.5 (press a part opens its card) | Not true. Mouse only; no menu hit-tests the picture |
| 2.6 (a roll and one press back) | **True of the paper:** the Style screen page has Random, Mutate and **Back one step**. So the requirement's "New" is already planned there, under other words (see section 3) |
| 2.7 (the player's mix is theirs) | True of the paper (no entry or pair refused) |
| 3.3, 3.4 (A opens, B folds or leaves; up and down rows, left and right change) | **Mostly true.** In Settings D-pad up and down move rows, left and right change the value, A accepts, B and Start close |
| 3.5 (shoulders change the level) | **Fits.** LB and RB are "previous and next tab" in every menu page today (`settings_action("tab_prev")`); the same meaning, here "previous and next level" |
| 3.6 (triggers turn the fighter) | **Free.** No menu reads a trigger today. The right stick is not read in menus either |
| 3.7 (X switches the picture, Y rolls) | **Free.** X and Y are unused in Settings (Y was "Reset this page" in the Rail mockup, never built). On the Set up page X toggles the second player (fighter-select paper) |
| 3.8 (the pad's hints along the bottom, the button's own picture) | **True.** Every Rail screen has them along the foot, per device, and they change with focus |
| 3.9 (the mouse and the keyboard reach everything) | True of menus; the part-press and the drag are New |
| 4.3 (earned things in the campaign's save, everything open in a quick fight) | True of the paper (Orb, 28 November) |
| 4.1, 4.4 (one record, sent as a file) | Data and Tools, not UI. The Style screen page leaves sharing out of the alpha |
| 4.6 (reached from the main menu and Set up the match, returns to where it was opened) | New, and ordinary: a page route like the Rail's |
| 5 (the inherited rules) | All are UI's existing rules: no markers over fighters, no fades, reduced motion, text floor, shape plus colour |

## 2. Stage A: what it costs and touches

Stage A is the frame, the level row, the picture switch, the folded panel, the pad rules, and one card (energy). Reads, with no art waiting on it.

**UI (mine):**
- A new widget `UiStyle` (plan, signature, draw, as `UiMenu` and `UiRail` are) for the frame: a centre clear for the fighter, two columns of cards, the level row, the panel, the foot hints. About the size of one Rail screen plus a 2D focus model. The Rail's tokens, focus bar, notch, glyphs and foot are reused.
- Wiring in `ui_hud.gd`: open and close, input mapping (the table above: LB and RB, triggers, X and Y, B in two steps), focus that is never lost or off screen. Two settings keys for what each player wears.
- Data: `ui/data` words and the switch; a `features.json` flag, off until the EP says.
- Checks: layout rows at the five usual windows and 1280 by 800, at the three text sizes, a focus walk that visits every control on a pad alone, B's two steps, the foot hints per device; a screen-sweep still; text_size_check and overflow_check rows.

**Not mine, needed first:**
- **Rendering and Animation:** the fighter on screen in a menu, powered up with the aura, a beam and a blast, free of a match, and **turned round** (3.6). The game draws its fighters in a match scene; there is no staged "show one fighter" mode. The line ends beside each part (1.4) need a point per part each frame: also theirs. This is the largest piece, and the part of stage A that is not UI.
- **VFX:** the recipe data and the switch `look_profiles`; the shader branches for the catalogue's new entries.
- **Camera:** the framing (centred, never leaving the screen, the eased move for the picture switch).
- **Tools/Netcode:** the saved looks file and what a match setup carries (the look is drawn only and never enters the hash).

**Order of size, my reading:** UI's part is smaller than the Rail pass (four screens). The staging is the long pole, and it is not UI's.

## 3. Clashes

- **The Rail's frame.** The Rail is a left rail and a right detail panel. This is a centre stage with cards on both sides. Same tokens and the same foot, a different frame: a fourth form, not a new Rail page. I'd keep the Rail's left rail out of this screen rather than squeeze three columns into 1,280 pixels.
- **Sliders against "never a slider".** The Style screen page has up to **five layers, each with five pickers and 15 sliders**, plus the whole-look Trails. Requirement 2.1 says a range is a row of numbered steps, not a slider, and one card open at a time. One energy card cannot hold five layers by 20 rows at 1,280 by 720. Either the card is a layer strip with one layer's rows open (a second level inside the card), or the first cut has fewer layers or rows. This is the biggest design cost hidden in "one card".
- **Two vocabularies for one thing.** The editor page says **Roll** and **Undo** on one button (Y, which turns into Undo after a roll). The Style screen page has **Random, Mutate and Back one step**: three actions. One button cannot be three. I'd keep Back one step on a button of its own and put Random and Mutate on Y with a second press.
- **B, and "unsaved".** B folds the card, then leaves (3.3); the Rail's B goes back one level, so it fits. But 3.3 says B asks "once if anything is unsaved", while 1.9 says there is no Apply and a change is live. Both can't stand: either every change is saved to the slot as it is made (and there is nothing to ask) or there is a draft. I'd say the first, and drop the ask.
- **Two columns at 1,280 by 720 and the text sizes.** The HUD's side columns are about 300 pixels wide at 1,280 by 720, so two card columns of that width leave about 650 pixels for the fighter. At the Larger text size the words need wider cards, so what is left for the fighter shrinks (I have not measured it for this screen). The requirement wants two columns kept at that size with fewer rows in sight; I'd keep them while the fighter keeps a clear width, fold to one column where it can't, as the preview does, and have a check say which windows fold.
- **Controller rule 3.2 (left and right cross the fighter to the other column).** Every menu so far uses left and right to change a value in a row. Here left and right on a folded card move across, and on an open card they change the choice (3.4): the same stick means two things depending on the card being open. It works (A opens, B folds), but the foot hint must change with it. This is for Controls' reading of section 3 as well.
- **Touch.** Parked (ADR 0011); the editor has none.
- **Words.** New words (card names, "Roll", "Undo", "not reached yet", the padlock's reason) go through Legal and Narrative; none are drafted here.

## 4. Open questions

**Game Design:**
- How many made fighters (the page says eight). Stage A saves **looks**, numbered 1 to 8, not fighters; the two are not the same thing, and the page and the Style screen page use the same number for different things.
- A guest's fighter in a quick fight: the Style screen page already says the look belongs to the **player** and that two identical looks get the second player's first two colours swapped. Whether player two may pick one of player one's saved looks is open.
- Does the preview use the fighter the player will wear, or a stand-in that the switch cycles (the Style screen page has one row for the two fighters)?

**Legal:**
- Typed names (4.5). The Style screen page says typed text is never allowed; the editor page allows a typed name on the player's own PC. Those two pages disagree.
- The words listed above.

**EP/Orb:**
- In the alpha or after. Stage A's cost is mostly Rendering's staging, so that decision is about their time more than mine.
- Whether the energy card's layers (five of them, with 15 sliders each) come in whole for the first cut.

## 5. What I'd do first, if Orb says yes

1. Ask Rendering for the staged fighter (powered up, free of a match, turnable) as a scene with a small interface: show, turn by an angle, a point per part, stop. Nothing for me to build until that exists.
2. Meanwhile build the frame as a mock on the HUD's own demo feed (no fighter, a plain stand-in drawn by the screen itself), with the pad walk and the checks, behind a switch. That is the part of stage A that is UI's and needs nothing from anyone.
3. Words to Legal and Narrative with the first still.
