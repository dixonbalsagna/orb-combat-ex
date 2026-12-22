# The menus, for a tool

For checks and tools that drive the start menu, so none of them reaches for a private name. It lives in `ui/hud/ui_hud.gd` (`UiHud`, the game's `ui_hud`).

| Call | What it gives or does |
| :--- | :--- |
| `menu_where()` | `{open, page, card, rows, focus}`. `page` is `"modes"`, `"setup"`, `"quit"`, `"lan"` or `""` (the single card); `card` is the network card when `page` is `"lan"`, else `""`; `rows` are the ids of the items up; `focus` is the lit one. Reading changes nothing |
| `menu_pick(id)` | Presses the item with that id, as the player's press does (its sound too). `false`, and nothing happens, when the menu is not up or has no such item |
| `menu_back()` | Presses Back. `false` when the menu is not up |

"Not up" is: no start menu, or settings or a loading screen over it (`open` is then `false` and the rest empty).

A host that backs out and quits:

```gdscript
hud.menu_pick("lan")                    # the network card
hud.menu_pick("host")                   # the setup page
hud.menu_pick("start")                  # hosting; menu_where().card says how far it is
while hud.menu_where()["page"] == "lan":
	hud.menu_back()                     # a few frames apart
hud.menu_pick("quit")                   # the question; its rows come from menu_where().rows
```

Nothing here is drawn or saved, and nothing reaches the sim.

The ids are the ones on the screen that is up. With LAN and Online both ready, the mode list needs about 670 px of height; under that the start menu is the single card, which has no `online` or `lan` item, and `menu_pick` returns false for them. A tool that wants those drives a window of 1280x720 or larger.
