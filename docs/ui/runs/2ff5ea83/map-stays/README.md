# The planet map stays (for the second copy)

`map-stays.patch`: `ui/core/ui_layout.gd`, `ui/tools/hud_check.gd`, `ui/data/options.json`, `localization/pseudo/ui/data/options.json`, `docs/ui/planet-map.md`. UI's own paths; no grant.

**The fault.** On Auto, the layout left the map out when even the Small disc cost the control list under it a row. During a match's opening the control guide is up, so the map blinked off and on (QA's timing on the copy).

**The fix.** On Auto the map is never left out. It is Medium, steps down to Small for the list's rows, and where Small still does not leave them, the list gives way. Once Small at a picture size it stays Small there, so nothing flips back and forth. A picked Small, Medium or Large is as before.

**What changes for a player.** After an opening that needed the step, the map stays Small on that screen for the rest of the sitting, where before it came back Medium.

**Rows** (`_planet_map_rules`, 96 checks, 0 failed with the fix). On the code before it four rows fail:

- the control list's rows and the sides change, as in a real opening: the map is left out in 8 to 10 of 20 steps at every screen size;
- never left out at any screen or text size;
- the opening's first 20 s, tick by tick, at 1280x800 and 1920x1080: the size changes under the guide. (This one shows no frames off, because nothing is held or crossed in it.)

The old row that expected the map to be left out is replaced.

**Words.** The setting's help loses "or hidden": "Auto is Medium, drawn smaller when your control list needs the room."

Apply with `git apply`.
