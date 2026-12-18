# Narration: three rules for any spoken menu (2026-12-18)

Accessibility and Localization. For UI and Tools to point to. Source: Legal's RL-410, condition (d): if the game speaks the focused row aloud, the flashing notice is spoken before "I understand, start".

## Where it stands (main 2db78dae0)

The game speaks nothing. There is no `tts_speak` call and no `accessibility_name`, `accessibility_description`, `accessibility_live` or role set anywhere in `ui/`, `render/` or `audio/`. The menus are drawn by one custom Control, and the lit row is a drawn highlight (a state variable), not a Godot focus, so no focus event exists to announce. Godot 4.7.2 has a screen-reader layer (AccessKit; project setting `accessibility/general/accessibility_support`, default Auto: on when a screen reader runs). With nothing named, a reader hears only the window's title. So condition (d) holds as it stands. Checked headless; **not heard with a real screen reader**, and web builds are unchecked.

## The rules, for the day anything speaks

These apply to the setup page with "I understand, start" (the testers' package, RL-410) and to any page that carries the flashing notice.

1. **The notice comes first, in full, and is not cut off.** On opening the page, speak the notice with its lock line as one utterance before any row. A later focus change must not interrupt it: queue it, and never let the focused row replace it.
2. **Start waits for the notice to be spoken.** RL-410 (b)'s wait of about a second is too short for speech. With narration on, "I understand, start" takes no press until the notice has finished being spoken. Back and B stay immediate (RL-410 (c)).
3. **One source for the words.** The spoken notice is the drawn notice's own text from `ui/data`, in the player's language, so the two cannot differ.

## What would count as speaking

Any of: a `DisplayServer.tts_speak` call, an `accessibility_*` property set on a Control in `ui/`, or a call to `DisplayServer.accessibility_*`. Tools' check (a data-job step) looks for these; a hit needs these rules met, and Accessibility to read it.

## Not covered

- Narration of the match itself, the HUD, or anything but the setup page's order of speech.
- The OS "reduce animation" preference (`DisplayServer.accessibility_should_reduce_animation`), which the game does not read.
- Audit item 10 (`audit-2026-10-28.md`): screen reader and menu narration are still not built, and P3.
