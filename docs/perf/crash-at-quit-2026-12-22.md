# Does the game crash when you quit? (2026-12-22)

Performance and Platform, at the EP's request. **No. Every quit of an unchanged build ended cleanly (exit code 0). The segmentation faults in my timing runs were caused by my own hook.**

## The runs

Orb's current copy (790c2477, from its zip) and the rehearsal build of b8dc421f9, each unzipped into scratch with a throwaway data folder, in a hidden window (`tools/machine/window-guard.mjs`), with real sound. Exit codes are Windows' own.

| How it was quit | 790c2477 | b8dc421f9 |
| :-- | :-: | :-: |
| The pause menu's "Close the game", keys, mid-match | 0 | not run |
| The start menu's "Close the game" row, then keys | 0 | not run |
| Closing the window mid-match (a real close message) | 0 | 0 |
| Closing the window at the start menu | 0 | 0 |
| Straight out of a match, from code | 0 | 0 |
| A plain run that ends itself, nothing added to the build | 0 | 0 |

The program itself is unchanged in every run. To press the keys and ask for the close, `tools/quit_driver.gd` was loaded beside it by an `override.cfg`. The two plain runs had nothing added at all. The b8dc421f9 pause and menu runs never started (another session's captures held the machine); I have not compared the menu code of the two builds, so I claim only what ran.

## What the 139 was

`chase_frame.gd` kept its pad, an object with a script, in `Engine` meta and never took it out. Godot frees it after the scripts are gone, and the program faults (0xC0000005). Shown on the unchanged copy of 790c2477 with an added node that does only that: **kept, 0xC0000005; taken out before quitting, 0.** The hook now takes it out. The shipped code puts only a true/false flag there. A rule for any test hook: never leave an object in `Engine` meta at quit.

The meet reading's figures were written before the fault and stand.

## The error box is something else

Windows' log has two "Application Error" boxes with code 0xc06d007f (21 December, 21:33 and 22:21). **Both name `Godot_v4.7.2-stable_win64.exe`, the engine our tools run, and none names the game.** The code means a function was not found in a DLL loaded on demand. Which DLL and which run, the log does not say, and I have not found out. It is not explained by this page.

## Not covered

- Hosting or joining a network game, then quitting (it would open the network and the firewall box).
- Quitting while a match is loading, or after a long session.
- A controller or the mouse.
- `--bench`, which the window guard requires, skips the loading stage, the intro, the how-to card and the saved settings, and turns vsync off.
