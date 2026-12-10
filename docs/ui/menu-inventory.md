# The menus today, the Rail's rules, and what a map screen would cost (UI & UX, 2026-12-10)

Input for the stand-in's menus-and-campaign prototype. Read from the code and the pages on main `2cc19da80`. **Nothing was run or captured**, so every fault below is from reading, from an earlier still, or from a report on file, and says which.

Pictures: the start menu's pages at 1280 by 800 are in `docs/ui/runs/def3445a/screen-sweep/` (14 November, so some words have changed since). For pause, Settings and match over there is no current still of the built Rail; the mockup (`docs/ui/mockups/menus-modern/a-rail.html`, pictures in `docs/ui/runs/397a7adf/menus/a-rail-*.png`) is the nearest.

**One thing to settle before prototyping a campaign screen:** the campaign design says there is no map screen (`docs/design/campaign.md` section 2.3: the places lie along the ring, you choose by flying, and the edge of the screen may carry a small beacon for each). A map or campaign screen is either a screen for something else (picking an arc or episode, seeing progress) or a change to that design. That is not UI's call.

## 1. Inventory

There is no separate title screen and no separate fighter select: the list of modes is the first screen, and fighters are rows on the setup. "HUD" below is `ui/hud/ui_hud.gd`, which holds every screen's opening, closing and input.

### The way into a match

| Screen | Where | Rail | The player decides | Known faults and limits |
| :--- | :--- | :--- | :--- | :--- |
| **List of modes** (the first screen; also pause, Main menu) | `ui/widgets/ui_menu.gd` (`rail_list_plan`); rows from `ui/data/modes.json` | Yes | A mode; Quit; Back to the match (mid-match); Not now (browser) | Only Against the computer and Two players, one PC are playable; the other six say Coming (Horde and the network row can be switched on in some builds). Campaign is one of them. B does nothing on the first screen in the installed game |
| **Set up the match** | `ui_menu.gd` (`rail_plan`) | Yes | Each player's device and fighter, the computer's level, planet size (only when there is a choice of two), five comfort switches, then I understand, start | Fighters are names with arrows: no picture, no description. Two players can't pick the same fighter (no second colour). Whether the comfort switches belong here or in Settings is an open question for Orb |
| **Single start card** (the fallback) | `ui_menu.gd` (`plan`) | No (a centred card, or a Rail without pages) | The same, in one screen, with a Players row | Shown when the window can't hold both pages (about 720 pixels tall is needed), is narrow, or is touch. **Its Players row still swaps a row two below when you press left or right**, which is half of the 9 November d-pad report |
| **Close the game?** | `ui_menu.gd`, `ui_pause.gd` | Yes | Close or Stay (Stay lit first) | None known |
| **Play over a network** (host or join, code entry, waiting) | `ui/widgets/ui_lan.gd`, `ui/core/ui_lan_flow.gd` | Yes | Host or join; a code; ready | Network builds only |
| **Making the planet** | `ui/widgets/ui_loading.gd` | No | Back (cancel) | None known |
| **Intro** | the game's own, not a menu | n/a | Any press skips | n/a |

### During and after a match

| Screen | Where | Rail | The player decides | Known faults and limits |
| :--- | :--- | :--- | :--- | :--- |
| **Pause** (also when a controller drops or the window loses focus) | `ui/widgets/ui_pause.gd` | Yes | Resume, How to play, Settings, Send feedback, About, hand player two back, Main menu, New match, Quit | The 9 November "paused with no menu" report is fixed in the code (the menus keep their own clock); QA's register still lists it as open and not re-read (PR-045). A network pause has no New match |
| **Start a new match?** | `ui_pause.gd` | Yes | Yes or keep playing (keep lit first) | None known |
| **Match over** (the only results screen) | `ui_pause.gd` | Yes | Play again, Save this match, Main menu, Send feedback, Quit | The rail covers the left 30% of the screen, where player one's name plate and speech are. The result is one line and two damage counts; there is no summary of the fight |

### Screens opened from the menus

| Screen | Where | Rail | The player decides | Known faults and limits |
| :--- | :--- | :--- | :--- | :--- |
| **Settings** | `ui/widgets/ui_settings.gd`, rows in `ui/data/settings.json` and `options.json` | Its own Rail skin: tabs across the top (LB and RB), rows on the left, help on the right; no rail | Every option; they apply and save at once | Long: about 100 rows in the data across seven tabs (some hidden until their feature exists), Controls alone 39. "Reset this page" from the mockup is not built |
| **Remap controls** | `ui_settings.gd`, `ui/core/ui_remap_model.gd` | No (its card) | Which button does what, per player | Looks like the old menus |
| **How to play, About, licences** | `ui/widgets/ui_howto.gd`, `ui_licences.gd`, `ui/data/howto.json` | No (a paged card) | Reading only | **The "Reading the fight" page is out of date**: it describes a flashing ring, finishing-move rings, a damage box and a planet strip that are no longer drawn |
| **Send feedback / save a report** | `ui/widgets/ui_feedback.gd` | No (a panel) | Tags, a note, copy or save | Typing needs a keyboard or a click; a pad can work the buttons |
| **The flashing-effects notice, read again** | `ui/widgets/ui_notice.gd`, from Settings | No | Close | None known |

**Not built:** results beyond match over, any campaign or run screen (paper only), a fighter select with portraits, practice, two against two, custom planet. `docs/ui/run-mode-screens.md` draws offers between fights, but it is older than the campaign design and than two rules since (no dissolves; no counts of people), so don't copy it as it stands.

### Faults across all menus

- **The 9 November d-pad report** (up and down uneven; left and right change the row below) is fixed on the list and the setup: up and down wrap, left and right change only the lit row. It remains on the single card (above). Orb has not confirmed either way (PR-050).
- **Only the start menu wraps.** On pause and Settings up and down stop at the ends.
- **No hold-to-repeat on a controller:** one press or one stick push is one step. Long lists are slow.
- **The mouse does not light a row by hovering;** only a click does.
- **One cursor for everyone.** Any controller moves it; the menus don't know which player pressed.

## 2. The Rail's rules

One frame (`ui/widgets/ui_rail.gd`): **a dark rail down the left edge with the screen's name and its choices, one lit row, the detail on the right, and the buttons for your device at the bottom of the rail.** Each screen still lays itself out with the shared helpers; there is no single "menu screen" widget.

**Layout grid and safe area**
- Designed at 1920 by 1080; everything scales by the smaller of width/1920 and height/1080 (0.667 on a Steam Deck).
- The rail is 30% of the width on pause and match over (300 to 480 design px), 34% on start, setup, the mode list and network cards (340 to 520).
- Rail content starts 34 design px from the left (at least 20). The detail sits on the right with a 3 to 4% margin; the setup's Start button is bottom right.
- There is no column grid. Cards are rounded dark panels with a small capital kicker over their lines.
- Used only on windows at least 1000 by 600, at least 1.3 to 1, and not touch; anything else gets the older card layouts.
- **Gap:** the Rail uses its own margins and does not read the HUD's safe area (4% by 4.5%). At 1280 by 800 its left margin is about 23 px.

**Focus and the lit row**
- One focus. The lit row is a solid light bar with dark text and a small gold notch. It slides to the new row.
- Buttons outside the rail (Start, Back, Not now) take a 3 px light ring instead. Settings uses a ring on its rows.
- A row with a value shows it at the right: choices side by side with the chosen one a pill, a name between two arrows, or a switch.
- A row not yet available is dimmed and says why (Coming).
- A question that loses something opens with the safe answer lit.

**Back and confirm**
- Move: d-pad or left stick (arrows or WASD). Change the lit row's value: left and right. Confirm: A (Enter, Space). Back: B (Esc); Start does the same. Settings tabs: LB and RB (Q, E). X and Y are unused.
- Back goes up one level: setup to the list with the mode still lit; a question to "no"; Settings closes (nothing to cancel, changes are already saved); pause resumes; match over moves the light to Play again.

**Pad hints along the bottom**
- Glyph and word pairs (Choose, Select, Back), drawn at the foot of the rail, wrapping to a second line; the version line sits under them.
- They follow the device last used and the player's glyph style: a pad shows pad marks, a keyboard shows key caps, never both.

**Text sizes** (design px, then at 1280 by 800)

| Use | Design | Deck |
| :--- | ---: | ---: |
| Screen title | 40 | 27 |
| Row | 25 | 17 |
| Row value | 19 | 14 |
| Small lines, hints | 17 | 14 |
| Kicker | 15 | 14 |

- Nothing is smaller than 14 real px. Rows are at least 48 dp tall.
- The Text size setting (Normal, Large 1.25, Larger 1.5) scales them. A line that doesn't fit steps down (rows to 80% at most) before the screen gives up on the Rail.
- Everything is the engine's built-in font.

**Colour and contrast** (`ui/core/ui_look.gd`; ratios computed from the values)

| Pair | Where | Ratio |
| :--- | :--- | ---: |
| Light ink `#f4f1ea` on panel `#0b0d14` | titles, rows | 17.2 : 1 |
| Dim ink `#b9b6ad` on panel | help, hints | 9.6 : 1 |
| Dark ink `#10121a` on the lit bar | the lit row | 16.6 : 1 |
| Near-black on gold | the Start button | 11.2 : 1 |
| Light ink at 45% on panel | a dimmed row | 4.1 : 1 |

- Gold is only the Start button, the notch and a chosen pill on the lit row. The notch on the light bar is faint (1.5 : 1): **the bar carries the focus, not the notch.**
- Colour never carries a meaning on its own: add a shape, a word or an icon.
- The pause dims the world behind it (40%); the start menu is a plain dark ground.

**Motion and reduced motion**
- The rail slides in from the left and the detail from the right in 180 ms; the lit bar moves in 140 ms; both ease out.
- With Reduced motion on, both cut.
- Nothing fades, wipes, dissolves, blurs or pulses. This is Orb's rule, not a preference.

**How a new screen joins the frame**
1. A **plan**: pure geometry returning the rows with their ids and rectangles, the focus, and `fits`. Use `UiRail.metrics`, `draw_panel`, `draw_bar`, `draw_row_text`, `draw_card` and `hint_entries`.
2. A **signature** (what would make the picture change) and a **draw**. The screen gets its own cached layer and redraws only when the signature changes.
3. In the HUD: open and close, input as `up / down / left / right / accept / back`, the menu sounds, and holding the match if one is running.
4. A decision about small windows: a fallback layout, or the screen is not offered there.
5. Words in `ui/data/terms.json`, the strings page and the pseudo-locale regenerated; new words go to Legal and Orb.
6. A switch in `features.json`, geometry checks at many sizes in `hud_check`, and a state in the screen sweep.

## 3. A map screen in Godot: what would be easy and hard

Plain notes, not a design.

**The planet**
- The fight's world is a loop. **A flat strip that scrolls and wraps** is the cheapest and truest picture: draw it twice across the seam. A drawn circle (ring) is about as cheap.
- **A rotating globe** is moderate to hard. `ui/widgets/ui_planet_map.gd` (built, switched off) already turns a point on a sphere into a screen position with front and back, and keeps a trail. A textured globe would need a small shader and a land picture from Rendering or World (`docs/ui/planet-map.md`: proposed, not built). Places would need positions on a globe, which is World's to give.
- Anything that turns or scrolls changes every frame, so it can't use the redraw cache the menus rely on. It should be its own layer, ideally a shader moved by a few numbers, with the web build and the Compatibility renderer in mind.
- Stylized art (hand-drawn land, clouds, glows) is Art's and Rendering's work, not something drawn from UI code in reasonable time.

**Icons and labels**
- There is no icon image set: icons are shapes drawn in code (`ui/core/ui_icons.gd`). A handful of place kinds is cheap; detailed ones are not.
- Each kind needs its own shape, readable at about 24 px on the Deck, not told apart by colour.
- Labels are the harder part: nothing lays them out for us. Overlaps, labels near the edge or behind a globe, longer translated words and the Larger text setting are all hand work.

**Choosing on a map with a pad**
- Our menus are lists. Moving freely between places on a map needs new logic (which place is "to the left"), and it is where pad menus usually feel bad.
- **Cheapest that fits the Rail:** the places are rows in the rail, and the map on the right turns or scrolls to the lit one. No free cursor at all.

**A co-op partner's cursor**
- Today there is one focus and every controller drives it. A second cursor needs: which controller belongs to which player (Controls knows this in play; the menus don't ask), two focus states, two marks told apart by shape, hints for two devices, a rule for confirming (either player, or both ready), and what happens on join, leave or unplug.
- That is the largest piece of new UI work on this list. A cheaper first version: one shared cursor, with the second player able to confirm or point.
- Across a network it is larger again: the other side's cursor would have to be sent, which Netcode does not do for menus.

**Other things a prototype should not assume**
- Nothing saves campaign progress yet: the menus save settings and the last choices only.
- A prototype in a browser page can fade, blur and animate freely; the game can't. Keep to slides, eased turns and cuts, or the result won't survive the move into Godot.
