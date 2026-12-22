# The planet map (UI & UX; built 2026-12-10)

A small globe at the top left, under player one's plate, with a line where you have flown (red; light yellow in two color-blind modes). Orb asked for it from the October flight prototype ("the minimap with the trail showing the path around the planet was a nice detail"), for good, with a toggle and sizes. The basis is section 3 of the stand-in's page, `docs/ep/proposals/pile-on-feel.md`.

**Switch:** `planet_map` in `ui/data/features.json`, **off on main**. On in Orb's builds through the build tool. Whether it is on by default on main waits for Orb's yes.

## 1. What it draws

| | |
| :--- | :--- |
| **The planet** | Its own land in quiet colours, copied once a match from the field the sim already built |
| **The ring you are on** | A faint loop round the globe. When the ring swings, the loop tilts |
| **Your flight** | A line for the whole match, dark-edged so it reads on any land. The newest lap is full width; older flight is thinner, with a 1 px edge |
| **The line's colour** | Orb's red. With Color-blind mode protan or deutan it is light yellow (#ffd23f): the red reads as plains, desert and forest there |
| **You** | A bright dot. A second person is a diamond |
| **Cities and towns** | Faint specks, standing or not. The map counts nothing |
| **A partner's call** (two against two) | The triangle, as before |

No enemies the computer drives, no labels, numbers or arrows. With nobody playing (watching), the first two fighters are on it and the first one's line is drawn. In Pile-On only the people are on it.

## 2. Where the position comes from

The sim stores the line the fight runs on as a great circle (`S.frame`: the point at strip x0 and the heading there). A body's place is the same sums `SimField.placeIn` does, done in the UI from those numbers, so nothing in the sim is called or written. The line turns when the ring swings, so the trail follows the real path.

- The land is read from the field's bake (`SimField._F`: a private static, read only) and the cities from its planet.
- The feed reaches the HUD through `UiSimBridge.planet_map`, which the existing `patch` call runs every frame: **no change outside `ui/`**.
- A world with no line (the hand-made arena, an older planet generation) has no map.

## 3. How it moves

It turns, eased, to keep you on the near side, never faster than 2.1 radians a second, so it never jumps. Its "up" is carried along, so flying over a pole does not spin it. With Reduce motion it holds still and turns in one step once you are 35 degrees from the middle.

With two marks it faces the middle of the pair until they are 100 degrees apart, then faces the first player's flight alone, and goes back to the pair only under 80. The margin stops a pair swaying about a quarter turn from flipping it.

## 4. Size and place

One Settings row, Display, **Planet map: Off, Auto, Small, Medium, Large** (Auto by default: Medium, giving way to the control list). Its help says who is the dot and who the diamond, and, only while `planet_map_over` is on, that Off also hides the map after a match (Legal RL-394).

The disc is a share of the screen's height, and never more than **2.7% of the screen's area**, under the 2.8% a flash needs, so a turning globe cannot count as one:

| Screen | Small | Medium | Large | Large as a share of height | Large's disc area |
| :-- | --: | --: | --: | --: | --: |
| 1280x720 | 102 | 144 | 177 | 0.25 | 2.67% |
| 1280x800 (Steam Deck) | 114 | 160 | 187 | 0.23 | 2.68% |
| 1366x768 | 109 | 153 | 189 | 0.25 | 2.67% |
| 1024x768 | 109 | 153 | 164 | 0.21 | 2.69% |
| 1920x1080 | 154 | 216 | 266 | 0.25 | 2.68% |
| 2560x1080 | 154 | 216 | 270 | 0.25 | 2.07% |
| 3840x2160 | 308 | 432 | 533 | 0.25 | 2.69% |

**Large was asked for as a quarter of the height. A flat quarter does not fit** (3.07% on the Deck, 3.68% on a 4:3 screen), so it is trimmed to the area line. The measure is the disc, which is what is drawn; the October paper quoted the disc's bounding square, by which Large reads 3.4%.

**Why top left, and not the bottom centre of the October paper.** It was built at bottom centre first. Medium and Large rise into the fighters' space there, and in a computer match a fighter was behind them in 266 of 289 samples, so the size setting did nothing. At the top left, outside the fighters' space, a fighter was behind it in 0 of 289.

**What moves for it.** The left column's wound cards, prompts and control list start below the globe. The speaker's face on that side stays inside the speech panel instead of standing above it. **On Auto the map is never left out** (EP, 2026-12-22; it blinked through a match's opening when it was): the globe is drawn Medium; where Medium would leave the control list fewer rows than with no map it is drawn Small, and where even Small would, **the list gives way**, not the map. Once it has stepped down to Small at a picture size it stays Small there, so nothing flips back and forth. With Control hints Off, Auto is always Medium. **A picked Small, Medium or Large is drawn as picked** (EP, 2026-12-11: a size that did nothing would not be a setting, and a picked Medium must differ from Auto), so a picked size can cost the list rows: Large one to three from 720p up (at 1280x720: four rows for five at Normal, one for four at Larger), Medium up to two at Larger text on 720p, and in a 1024x576 window any picked size can leave it none at bigger text. In a window under 600 high at bigger text, a disc that would push the button row under it onto the speech panel is trimmed a little instead. Nothing on the right side or in the middle moves.

**A full control list runs its first lines beside the disc** (EP, 2026-12-22), in a second small panel to the right of the globe, so the globe takes no line from it: at Normal text it loses no more than with no map at all, from 960x540 up, and nothing from 1280x720 up. The globe does not move. Only lines that fit across go there, in order, each line's words after its own glyphs; a teaching line never does. Lines about to be cut are first closed up to a pixel apart, with a one-pixel edge above and below the panel. If they would still be cut, the greyed lines (a button with no move yet) give up their words "not yet" and stay greyed, so none wraps to a second line. All of this is the same on a pad. The compact list (after the opening, unless Control hints is Always) is as it was.

**If a player's fighter gets behind it, the globe stays and is cut away where they are** (2026-12-21, after Orb saw it vanish): an oval the size of their body box, hard-edged, moving with them, so they pass in front of it. Nothing is drawn over a fighter and nothing blinks. It still keeps its line while cut. It steps out only for an intro or a letterbox. Enemies are not cut for. A fighter larger than the globe covers it whole. The globe goes by where the fighter is on the screen, not by the anchor's "visible", which is false in one view for player two (and for player one past the unshown divider): until 2026-12-21 the globe was drawn over them there. A distance chip that would sit on it goes just under it. A touch screen keeps the old small ring-map slot (phone work is parked).

## 5. The whole flight, on the match-over card

**Switch:** `planet_map_over`, off, on top of `planet_map`. The Planet map row's Off hides it too.

A card on the right, **Where you flew**, with two globes side by side: the side your flight ended on (you in the middle) and the far side. Between them they show the whole line, and nothing turns. A second player has a line and a diamond.

- The match's facts (and the join line above them) move up to just under the right-hand plate to make room, so it also shows in a one-player match at Larger text on 720p and 800p. The middle of the screen and the speech lanes stay clear.
- Each globe is up to 30% of the screen's height (213 px at 1280x720). On a short or narrow screen, a touch screen, or the older card layout, there is no map and the card is as it was.
- It slides in with the rest of the card and then stands still. With Reduce motion it cuts.
- **It stands off the fighters.** With a body under it, it moves to another place (lower, or beside the rail, then the same places smaller) in one cut, and stays there. It changes at most once a second. With no clear place it is not drawn. The match's facts card does not move for a body.

## 6. Not built

- **A globe in each half of a split screen.** Two of them would double the turning area past the flash line. One globe, for the screen.
- **The extra readouts** (laps, seed) in dev builds.
- **The campaign screen's map** being the same globe.

## 7. Cost

One quad with a small shader for the land; turning it changes three numbers. The land picture is 456 by 76 pixels, copied a face a frame at the match's start. The line, marks and loop are redrawn only when something moves a pixel: at most 700 points of trail. One new shader compiles the first time the map is shown.
