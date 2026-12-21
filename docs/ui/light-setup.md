# The Light setup: the row and the one-time offer (UI & UX, 2026-12-20; docs/perf/light-setup-2026-12-20.md)

Behind `features.json` `light_setup` (false): UI's mirror of Rendering's levers (the 30 fps cap, the fixed 1280x800 render size, the ground stride, the civilian cut, the probe). The host turns it on when they are live, so there is never a row or a question for something that does nothing. Nothing here touches the sim. Words: Legal reads them with the row.

| Piece | Where | What the player sees |
| :--- | :--- | :--- |
| The row | `options.json` `performance` (auto, standard, light; default auto), Display, after Beam detail | "Performance: Auto / Standard / Light". After the offer's Yes it reads "Light (your choice)" (`performance_chosen`, a saved flag with no row of its own); picking the row by hand clears the flag. The help: Auto keeps the full game and offers the Light setup once if the computer is slow, never switching by itself; Standard is full detail; Light is a smaller, steadier picture at 30 frames a second, stretched to the screen. |
| The offer | `UiHud.offer_light(quiet)`, on the pause card's ask (as Quit's "Close the game?" is) | "This computer is running the game slowly. Use the Light setup?" with **Yes** and **Not now**, the focus on Not now so a stray press says no. Never inside a fight: the host calls it at a quiet moment (between rounds or at the results) and says so with `quiet`; a card, a menu or Settings being open puts it off (it returns false and the host asks again). At the results it sits on the card that is there and hands it back. |

## The interface

- **Setting keys (agreed with Rendering through the EP):** `performance` and `performance_chosen`. Rendering applies Light on `option_changed("performance", ...)`.
- **The offer:** Rendering's probe calls `hud.offer_light(true)` at a quiet moment. The HUD emits `perf_offer_shown` when the card is up (the host marks it asked: once only, and the 25% size re-read are Rendering's), and `perf_offer_declined` on Not now. Yes emits `option_changed("performance", "light")` then `option_changed("performance_chosen", true)`.
- The card pauses the match as the pause card does (`pause_menu_opened` / `pause_menu_closed`), so a question never lands in the middle of a fight even if the host asks late.
- **What Light does** is Rendering's and Animation's, applied on `option_changed("performance", "light")`: the 30 fps cap, the fixed render size, the ground stride and civilian cut, animation quality set to `quality_pref = "low"` (not "minimal") and effects at LOW. UI only emits the choice; the Effects quality row stays as the player has it.
