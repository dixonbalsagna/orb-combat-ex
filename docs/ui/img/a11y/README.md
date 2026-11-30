# Stills for Accessibility (UI & UX, 2026-11-29)

From a web export of the **real game** (its own start scene, not the HUD demo), main at 05c68e60 plus the `a11y-first` patch, at 1280x720 and 1280x800 (one folder each). A scratch-only driver opened the screens; nothing else was changed. Taken with `tools/machine/capture.mjs`.

**The pictures are not in git** (`.gitignore` here): most show fighter art that is still in progress. They are on this PC only.

| File | What |
| :-- | :-- |
| `start-1-modes`, `start-2-setup` | The start menu's two pages |
| `settings-<section>-<n>` | Every Settings section, one player, keyboard; long sections in pages |
| `hud-colour-<preset>` | The HUD in each colour-blind preset, the fight frozen at one instant |
| `hud-legend-<preset>` | The same with the fight running and Control hints at "always", so the legend shows (each preset is a slightly later moment) |
| `pause-after-focus-loss` | The web build after its canvas lost focus |

## Read with these in mind

- A web build has no **Window** row (the browser has its own full screen); a desktop build shows it first under Display.
- In `hud-colour-*` nobody is badly hurt yet, so no wear colour shows.
- The HUD draws no damage rings on main (`minimal_hud`), so no picture can show them.
- At 1280x800 the Signature chip shows its mark without the word.
- A keyboard player can be taught "RB + right stick: fire back" (controller words; keyboard wording is waiting on Game Design).
