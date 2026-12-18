# A friend's first presses on Orb's copy `454c53c0`, counted (items 6 and the stop path of `docs/ep/proposals/first-five-minutes.md`)

QA, 2026-12-18, for the EP. The copy is the zip of 17 December (sha256 `f03d4971a8ef6d3a2890adb71dad13b56b7af142e943474f82b169f4514e56ec`), unpacked in scratch, run from there; nothing in `homework/` was written. Fresh user data for every run (one folder each), headless, 1280 by 720, simulated pad and keyboard presses, no network. Nobody looked at a picture; every "screen" below is the game's own state (which page, which row is lit, the words it draws) read before and after each press.

## Read this first: two things the headless run is not

1. **A window opens on the list of modes; a headless run opens on the demo.** The game shows the start menu at boot only when it has a real display (`ui_hud.setup`, `notice_auto_allowed`), and holds the first-run How to play card behind it. A headless run skips both, so its first screen is the card, then a demo match, and the way to the list is menu button, **Main menu**. The first run is kept as `logs/headless-as-is.txt` (15 presses, and a setup page with no flashing notice, because the menu is then opened "mid-match"). The counted walks (`pad-walk`, `keyboard-walk` and the rest) do first what the windowed boot does, by the same two calls (`show_start_menu(false)`, `show_howto(true)`), and press nothing until then. That is a reading of the code, not a seen window.
2. **A simulated pad is not a connected controller.** From a real controller, pressing Start on the setup page moves Player 1 from the keyboard to the controller (`ui_hud._menu_start`); here the seat stays on the keyboard until the probe hands it over. The press count does not change, but that switch itself is not proved.

## Verdict on item 6: 8 presses, none dead, the notice on screen first

| Path | Presses | Where |
| :--- | :--- | :--- |
| Pile-On, nothing changed on the setup page (Medium) | **8**: down, down, down, **A** (Pile-On), up, up, **A** (I understand, start), **B** (close the How to play card) | `logs/pad-walk.txt` |
| Same on a keyboard | **8**: Down x3, Enter, Up x2, Enter, Esc | `logs/keyboard-walk.txt` |
| Pile-On with Difficulty set to Easy | **17**: the 8 less up x2, plus down x4 to Difficulty, left x1, down x6 to the start row | `logs/pad-walk-easy.txt`, `keyboard-walk-easy.txt` |

- **Where the focus starts:** on the list, **Against the computer** (the first row); Pile-On is the fourth, so three presses down. On the setup page the lit row is **Players** (the top), not the start button; **I understand, start** is two presses up (up from the top goes to **Back**, then to the start row).
- **No press does nothing on the path.** On the path the first-run card opens after **I understand, start**, not at boot, and **B** (Esc on a keyboard) closes it; the run is then live (first tick about 3.7 s after Start, headless and indicative only; Performance owns the load time).
- **The flashing notice is on screen, in full, before the start button can be reached:** on arrival at the setup page the plan carries the whole notice (the three wrapped lines, equal to Legal's words in `ui/data`), its card is inside the 1280 by 720 screen, and the page fits. It is there from the first press on that page. Not seen as a picture. It is **not** drawn when the setup page is entered mid-match (pause, **Main menu**, a mode): by the code's own design ("the visitor read it before the first fight"). A friend reaches that only after a first Start.
- **Dead ends** (`logs/dead-ends.txt`, `logs/a-only.txt`):
  - On the list: **B**, the menu button, left and right do nothing (4 presses, nothing changes). **A** on a row marked Coming (Two against two) does nothing.
  - **A on the setup page's first row (Players) only flips 1 and 2 players.** Eight presses of **A** in a row never started a run (1, 2, 1, 2 ...). This is the stand-in's guess, now measured.
  - Against the computer and Two players, one PC have their own setup rows (no Players row; the lit row is Player 1).
- **Words the setup page draws** (`logs/page-words.txt`): rows Players (1, 2), Player 1 (Keyboard, Controller), fighters, Difficulty (Easy, Medium, Hard), planet size, Intros, Screen shake, Captions, Move guide, **I understand, start**, **Back**. Button hints at the foot: Choose, Select, Back.

## The stop path, word for word (the guide's "Quit, then Close the game")

It works as written, with the words as the game shows them. From a running Pile-On, one player, 15 s in:

| Way | Presses | Reads |
| :--- | :--- | :--- |
| Pad: menu button, down x7 to **Quit** (the last row), **A**, up x1 to **Close the game**, **A** | **11** | pause list Resume, How to play, Settings, Send feedback, About, Main menu, New match, **Quit**; the question "Close the game?" opens on **Stay** (`logs/stop-pad.txt`). With a second player in, the list has one more row (Player two: hand back to the computer): 12 |
| Keyboard: P, Down x7, Enter, Up, Enter | **11** | `logs/stop-keyboard.txt` |
| Keyboard, Esc over the match: Esc, Up, Enter | **3** | asks the same question at once (`logs/stop-esc.txt`) |
| From the list of modes: up x1 (wraps to **Quit**), **A**, down x1, **A** | **4** | `logs/stop-first-screen.txt` |

The program closed (exit 0) within four seconds of the last press in all four (the run's wall time less the press's own time since launch; the launch overhead is in that figure). **Quit** is in the pause list; `docs/ui/menus-rail.md` does not list it (a gap in that page, UI's). The shortest route to it the probe found was down seven times (the pause list does not wrap).

## Not covered

Anything seen or heard (the card's words and look, the notice as a picture, the wave banner), a real controller (including the keyboard-to-controller switch above), a Steam Deck, the web build, the load time on a person's PC, and a friends' package (this is Orb's copy: the list is not cut to rows with `testers` true, and there is no `testers_package` switch on).

## Files

`scripts/` is the 4d8ddb22/454c53c0 smoke probe with the walk cases added (`walk`, `walk_kb`, `walk_easy`, `walk_easy_kb`, `walk_a`, `walk_dead`, `walk_stop`, `walk_stop_kb`, `walk_stop_esc`, `walk_stop_menu`, `walk_labels`); `logs/` holds each run's `Q` lines, `runs.txt` (all exit 0, wall times) and `guide-word-check.txt`. To run: unzip the copy to `<scratch>/pkg/`, add an `override.cfg` beside the exe autoloading `q_probe.gd`, write `keys.json` with `keys.mjs <tree of the commit> <out>`, then `run.sh <log> <case> <data folder> <limit s>` with `SMOKE_DIR` and `REPO` set; the data folder's path must hold `walk-454c53c0`.
