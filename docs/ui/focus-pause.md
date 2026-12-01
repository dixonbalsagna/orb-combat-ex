# Switching away pauses (UI & UX, 2026-11-29; G20 row P4)

When the game's window loses focus (Alt-Tab, a click on another window or another tab) in a local match with a person playing, the pause card opens and the fight waits. Getting the focus back changes nothing: the player presses Resume.

It lives in the HUD (`ui/hud/ui_hud.gd`): Godot sends `NOTIFICATION_APPLICATION_FOCUS_OUT` to every node, so no host hook is needed. `render/core/main.gd` still lets go of held keys on the same notification.

Nothing opens:

- online, or while a replay plays (`UiHud.match_online`; **whoever builds either must set it**);
- when the computer plays both fighters;
- in the start menu, while a planet loads, after the match is over;
- while How to play, Settings, Send feedback or the flashing notice is up (the match already waits);
- while the developer's older HUD (F2) is up.

Checks: the `focus (...)` rows of `ui/tools/hud_check.gd`.

## Two settings that did nothing (rows C14 and H1)

- **Captions** (Settings and the start menu's box) names the gesture on a spoken line. It is listed only while Narrative's live barks are on (`data/narrative/live_barks.json` `enabled`). (Since 2026-11-30 the row is **Sound tags on lines**.) The row for sounds, **Captions** (was Cue captions), is a different one and stays (`docs/ui/sound-captions.md`).
- **Brace style** is listed only while `brace_live` is on (`ui/data/features.json`).

Saved choices are kept while a row is hidden.
