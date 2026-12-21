# Your aura, before hosting or joining

UI & UX, 2026-12-20, on the EP's brief from Orb's LAN playtest: "allow both players to customize their aura before joining/hosting and save this aura for later use." Reference: the stand-in's `docs/ep/proposals/aura-before-a-match-lessons.md` and Style screen page. Behind `aura_pick` (`ui/data/features.json`), off until the match draws the choice and sends it.

## What the player sees

- **On Host or Join:** a third button, "Your aura: Sparks, Gold", and a small sketch of it. Never a step in the way: Host and Join go straight on and wear what was worn last.
- **The card:** a sketch of a fighter wearing it, five pattern tiles, six colour swatches, eight saved slots, **Random** (lit first), **Undo**, **Save this look** and **Done**. One press wears a tile, a swatch or a filled slot. The one worn has a thick border and a tick.
- **Saved looks:** Save this look takes the first empty slot (or press an empty one). With all eight full it asks which to replace; Cancel or Back leaves them. Slots are numbered; no names are typed. On a short screen the three headings go.
- **Saved** as it is picked, in the player's file (`ui_prefs.json`, keys `aura` and `aura_slots`), and read back next time.

## What an aura is

`{"pattern": id, "colour": id or ""}`; `{}` is the fighter's own glow.

| | From | Choices |
| :--- | :--- | :--- |
| Pattern | the looks in `data/look/presets/` | Fighter's own, Sparks, Plasma waves, Cloud and rain, Strands |
| Color | `data/look/energy-catalogue.json` palettes | Original (the look's own), Blue, Gold, Green, Purple, Rainbow |

A colour picked on the fighter's own glow takes the first pattern, since the colour needs one to sit in.

## For the other owners

| Owner | What they read or call |
| :--- | :--- |
| Netcode | `UiHud.aura_of(0)` for the hello. Run whatever arrives through `UiAura.clean()`: only a pattern and a colour that draw come out. It never enters the sim or a hash |
| VFX | `UiHud.aura_changed(look)` and `aura_of(0)`: a look per slot, with their limits; the second player's first two colours swapped if both match (Game Design, 9 December) |
| Rendering | hands this PC's aura and the friend's to VFX at match start |

## Not here yet

- **The picture is a sketch,** and says so. The real drawing is VFX's shader; if VFX gives the menu a preview, it replaces the sketch.
- No layers, sliders or "Change more", and no names. Random is lit first; it is not a bigger button.
- The second player on one keyboard or a second pad: the ask was for play over a network.
- **Reduced motion:** the menu's sketch does not move. In a match it does not reach looks yet (VFX), and it must before anyone outside sees this.

The words are Narrative's (`docs/narrative/aura-card-words.md`), cleared by Legal (RL-431, RL-432). The preview's line is true only once a fight draws the chosen look, so `aura_pick` stays off until it does and QA has checked the sentence.
