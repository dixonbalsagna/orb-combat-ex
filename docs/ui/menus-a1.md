# The A1 menus: modes, setup, fighters, Quit (UI & UX, 2026-11-13; sprint A1; park `a1-start-flow`, not landed)

Briefs: A-MODES-01 (a list of modes), A-MODES-06 (a fighter for each player), A-MODES-11 (a Quit a pad can reach), A-UI-06 (the start menu's d-pad), A-TOOLS-07 (the version on the start menu). All on the Rail frame (docs/ui/menus-rail.md). Switch: `menu_modes` in `ui/data/features.json` (false in the park; it goes on with `menus_rail`). The words are for Orb to read before they are used.

## 1. The flow

1. **The list of modes** (the first screen). The rows come from `ui/data/modes.json`, in order: Against the computer, Two players one PC, Two against two one PC, Horde, Practice, Custom planet, Play over a network, Campaign. The first two are `ready`; the rest say **Coming** at the right, are dimmed, and A on them does nothing (their card says "This mode is not in the game yet."). A row appears as playable when its data row says `"state": "ready"` and gives `players`. Under the rows: Back to the match (when the menu was opened mid-match), Not now (the browser) and **Quit** (not in the browser). The card on the right is the lit mode's line. A version line ("Version 6a30b4c9", from the host's report context) sits at the bottom right.
2. **The setup** (A on a ready mode). Rows: Player 1 (Keyboard or Controller), **Player 1 fighter**, the computer's level (one player) or Player 2's device (two players), **Computer's fighter** or **Player 2 fighter**, Intros, Reduce flashing, Screen shake, Captions, Move guide (and Sound tags while the live barks are on); on the right Legal's notice word for word (not mid-match), "This match" (who plays whom: "Grist, Keyboard, Player 1 / Loupe, The computer, Medium"), Reduce flashing's line, **I understand, start** and **Back**. Back (B) returns to the list with the mode lit.
3. **Quit** asks once: "Close the game?" with **Close the game** and **Stay**, Stay lit first. B stays. The pause list and the match-over list end with Quit too and ask the same way; the keyboard's Escape (the host's) asks the same question and no longer closes the game at once (`UiHud.request_quit`, see the host grant).

## 2. The d-pad (A-UI-06)

On every page of the start menu Up and Down **wrap at both ends** (Up from the top is the last row, Down from the last is the first); the single card before the pages wraps too, and the pad-only shortcut that jumped Up to Start is gone, since Down now wraps the same way. Left and Right change only the lit row's own value: the setup has no Players row any more (the mode is chosen on the list), so nothing below the cursor swaps. The one exception is a fighter step onto the fighter the other player holds, which swaps the two (section 3). `hud_check` walks every row of the setup in all four directions and compares the rows and the values before and after; a recorded pad session on the list and the setup is in `docs/ui/runs/<sha>/a1-start-flow/`.

**The one-screen menu** (2026-12-11), used where the two pages do not fit, still had the Players row, and Left or Right on it swapped the row two below between the computer's level and player two's device. It now draws both rows, the one that does not apply dimmed and not a control, so nothing swaps. The rows the keys and the pad walk are unchanged. A touch screen keeps the single row.

## 3. Fighters (A-MODES-06)

The picks are read from `data/fighters/roster.json` (the practice dummy, role "reference", is left out); no fighter is named in code and the names shown are `ui/data/fighter_names.json`. Left and Right (or A) step the lit row through the roster. **Mirror picks are off** (`mirror_pick: false` in modes.json) because two of the same fighter cannot be told apart on screen yet (a second colour is decision 17, A4): the setup says so in plain words ("Two of the same fighter can't be told apart yet, so each player needs a different one."), and a step onto the other player's fighter gives that player the one just left, so a roster of two can still be picked from. What is missing for the mirror: Art's second colour for the same fighter. The menu config Start sends gains `mode`, `p1_fighter`, `p2_fighter` (roster ids). The sim already takes `slots` in the match setup; the host does not send it yet (grant in the park).

## 4. The testers' package

`features.json` `testers_package` (false) hides the rows whose `testers` is false: the campaign and the network row (decisions 13 and 18) until Orb answers. Tools' package build sets it.

## 5. Where it applies

**The two start pages show from 960 by 540, at any shape** (2026-12-22; no touch). The list of modes and the setup page have no card to fall back to that holds every entry, so they no longer need 1000 by 600, 1.3 to 1, or to fit whole: the list first takes a little more width (up to 46% of the window), so large text stays large and "Coming" is never larger than the name beside it; then rows close up (no gap, the smallest touch height, no kicker line, then the title at the rows' size), and a list that is still too long **scrolls** with the lit row in view, with a mark above and below where it goes on. The keys and the pad move the lit row as before; the mouse wheel moves it too, and a press on a mark brings the next row in. On the setup page a window too short for both cards drops "This match" (it repeats the rows) and keeps Legal's notice whole. No entry is ever left off. Under 960 by 540 the single card stays, as before.

**Tightening** (2026-12-01, the Captions box). The box takes a row. A Rail page that fitted without it and does not with it closes its rows up (no gap between them, less under the title), and then drops the small kicker line above the title; rows stay 48 dp. A page that did not fit without it is left alone, so no screen changes which form of the menu it gets. `hud_check` and `text_size_check` hold that.

The single screen has Quit too (2026-11-30; docs/ui/start-menu.md): the card on a touch screen or a small window, and the rail form on a window too short for the list of modes. If a screen stops being one the Rail lays out while the list or the setup is open (a touch, a narrower window), the single screen is drawn and **its** rows are the ones keys and pad walk; the page is kept and comes back with the Rail. Before this it drew the card and kept the list's rows underneath.

## 6. Not built here

- The planet key from the menu (A-WORLD-01) needs World's value for the round planet; the window row (A-PERF-08) needs Rendering's definitions; the report and "Save this match" rows follow Tools' hook (A-UI-02). Each is listed in the report's NEEDS FROM EP.
- Stable names for every row (A-MODES-08): every row already has a stable id in the plan (`items[].row`: mode ids from the data, `quit`, `quit_yes`, `quit_no`, `p1`, `f1`, `ai`, `p2`, `f2`, the box names, `start`, `back`, `not_now`); the smoke suite can ask the HUD for them (`UiHud.menu_plan()`, `pause_menu_plan()`).

## 7. The version line (A-TOOLS-07; docs/tools/version.md)

One small line in the quiet colour at the foot of the rail, under the hint strip, on the pause menu and on the start menu's pages: **"Version 0.1.7"** (the number is `version` in `build_info.json`, read by `UiFeedback.version_line`). On the match-over card it carries the build: **"Version 0.1.7 (build 59c6b195, 14 November 2026)"**, so a report says which build it came from. A build with no version number shows no line, never "unknown". On the list of modes, where a Back or Not now row makes the list too long to sit above it (1280 by 720 from a match was 11 px short, and the game fell back to the one-screen menu), the line stands at the right end of the last hint line instead. The line is for Orb to read before it is used; the saved report's line is Tools'.

## 8. Tiny windows

A window too small to lay out can make a width or a height negative; Godot answers `Rect2.encloses` or `intersects` on such a rectangle with an ERROR line on every frame (the headless mode smoke's). The plans of the start menu, the pause menu, Settings and the turn card ask `UiRail.holds` and `UiRail.meets` instead, which say no for a negative rectangle, so such a plan simply does not fit. `hud_check` plans at 0 by 0, 1 by 1, 64 by 64, 160 by 90 and 320 by 180.

## 9. The first match, across sessions (GW1b; World's A-WORLD-01, decision 2)

The host plays the fixed planet for the first match a player ever starts and draws the planet for the later ones. The flag is kept in the settings store (`UiPrefs`, key `played_match`), not for the session: `UiHud.first_match_played()` says whether a match has been started before, and the HUD sets it right after the host has been told (Start, and Play again), so the host still reads "no match yet" while it makes the first one. The host's grant uses it in place of its session flag.

## 10. Which planet (GW1b)

The host's report context gains `world` (`WorldDefault.describe(S)`: planet seed or 0 for the hand-made arena, generation, columns). The pause menu's and the match-over card's detail card say "Planet 7" (quiet colour, with the other lines); the saved match record carries `world`; the report says "World: Planet 7, generator 3, 4800 columns around" (or "The hand-made arena", or "unknown" where the host gave none). Words for Orb: "Planet {planet}", "The hand-made arena", "Planet {planet}, generator {gen}, {cols} columns around".

## 11. The planet size row (GW1c)

A cycle row "Planet size" in "Set up the match", after the fighters: the sizes World offers (`data/biomes/sizes.json`, `offered` true, in its order; today Medium alone, the file's other sizes being held), Medium first, with Left and Right (or A) stepping and wrapping and "Planet size: Medium" in the "This match" card. The choice is `planet_size` in the menu config (saved with the other choices) and the host sets the setup key `planetSize` from it. The row and its line in the "This match" card appear only when there is a choice: two offered sizes or more (`UiModes.size_row()`). With no sizes file, or with ONE offered size (GW1c lands with Medium alone; the others are `offered: false`), there is no row and no line: a cycle row of one choice would step to itself and look like a control that does nothing. The menu config still carries `planet_size` (the one size, Medium), which the host sends as `planetSize`; a named Medium plays the same as an unnamed one (World). Words for Orb: "Planet size", "Tiny", "Small", "Medium", "Big", "Huge".

## 12. Keyboard or controller (decision 20, second half)

Both work. The first visit to the list of modes (only) carries one quiet line under the list, in the help text's ink, with no box, icon or button: "You can play with a keyboard or a controller. A controller feels best." It is not shown with a controller plugged in, goes once the player goes on (and as soon as a controller is used), is remembered (`pad_tip_seen`), and is left out where the screen has no room for it (it never makes the list stop fitting). It is not on the flashing-effects warning. The start menu's button hints now follow the device last used (a key: keys; a button or a stick push: controller), and a menu opened with a controller plugged in starts with the controller's hints. In a match the unplug pause is the controller side (docs/ui/unplug-pause.md).

## 13. The AI line on the first screen (2026-11-28; the EP, A2)

Legal's fixed AI line (`docs/legal/page-fixed-lines.md`) with RL-305's addition of sound and music, word for word (`prompt.ai_line`; `hud_check` compares the two), in the help text's ink, on whichever screen is first:
- **the list of modes** (a window from about 1280 by 700 up): bottom right, under the card;
- **the single start card** (a shorter window, such as the 1152 by 648 the desktop build opens): under the Reduce flashing line.

Not on the setup page, nor mid-match. A window under 960 by 540 uses the old centred card, which does not carry it (How to play, About does).
