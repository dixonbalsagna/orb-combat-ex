# Park for Tools: quitting after hosting a co-op match, on GitHub's Windows machine (2026-12-22)

Performance and Platform, at the EP's request. **Written, never run, never parsed by Godot. Quitting after hosting is untested.** It is not run on Orb's PC: hosting opens network sockets, and that can raise a firewall box. The script and the driver both refuse anywhere but a GitHub-hosted runner.

## What it does

Starts the game, presses Play over a network, Host and Start through the menu's own functions, waits on "waiting for the other PC" for 8 seconds, presses Back to the list of modes, chooses "Close the game" and answers with the keys. The exit code must be 0. A control runs first: the same, with an object left in Engine meta, which must fault. If the control ends cleanly, the reading says nothing.

It uses the runner's own home-range address, as a player's PC would, and 127.0.0.1 if the runner has none; the log says which.

## Files, and where Tools would put them

| File | To |
| :-- | :-- |
| `host-quit.mjs`, `host_quit_driver.gd`, `control_object.gd` | `tools/first-run/host-quit/` (the workflow names that folder) |
| `host-quit.yml` | `.github/workflows/` |

## One thing Legal or Tools must settle first

The project's rule is that a build with the network code packed is made on Orb's PC and never by a CI run (RL-204, RL-262, RL-374; `desktop-local-build.mjs` refuses `--lan` there). So **the workflow runs the project, not an exported build, by default**: no build is made. Its `exported` box builds the program on the runner, quits it and deletes it, uploading nothing. That box should not be ticked until Legal says yes.

The project run uses the engine's editor build, not the release program. A fault at quit can differ between the two, so it is the weaker reading.

## Likely first failures

The driver calls the HUD's private functions (`_menu_activate`, `_lan_back`) by the names on main today, and has never met a compiler. A hosted runner may also have no sound device, so sound is not covered there.
