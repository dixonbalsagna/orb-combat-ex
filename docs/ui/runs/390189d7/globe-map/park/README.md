# Park: globe-map (UI & UX, 2026-12-10)

The planet map Orb asked for: a globe at the top left with a red line where you have flown. The full description is `docs/ui/planet-map.md` (in the patch). Only `ui/`, `docs/ui/` and the pseudo copies; no grant needed.

## Apply

```
git apply docs/ui/pending/globe-map/globe-map.patch
```

One new script and its `.uid`: `ui/widgets/ui_globe_land.gd`. Checked on a fresh copy of main `a0dbaa3d1`; built on `4d67dcd63`, and none of these files changed between them.

**Switched off on main** (`planet_map` in `ui/data/features.json`). Orb's build needs the switch set true (a build-tool row).

## Pictures (`runs/`)

The same match, seed and tick either side, from web builds, 1280 by 720, Reduce flashing on.

| Files | What |
| :--- | :--- |
| `brawl-before.png`, `brawl-after-medium.png` | Two people mashing, tick 600. Unposed |
| `flight-before.png`, `flight-after-medium.png`, `flight-after-large.png` | **Posed:** a scratch-only hook flew both bodies about 1.6 times round the planet and swung the ring, in both builds, so the line has something to show. Tick 1500 (Large: tick 700) |

## Checks

| Check | Result |
| :--- | :--- |
| `hud_check` | 9008 checks, 0 failed (35 of them the map's) |
| `text_size_check` | 2702, 0 failed |
| `determinism.gd`, and with `--intro --seeds=2 --ticks=900` | passed, with the switch off and with it on |
| `golden.gd` | regenerated file identical |
| `content-screen`, `validate.js`, `pseudo --check` | exit 0; 0 errors; current |
| Flash clips `collapse-normal`, `collapse-reduced`, before and with the map on | identical in every column: 3 and 2.5 primary, 3.5 at the 15% lower area, both modes. **Main itself reads not-pass on these two**; the map does not move them |

## New words (for Legal)

- Row: **Planet map**, choices **Off, Small, Medium, Large**
- Help: **"A small globe at the top left with a red line where you have flown."**

## Things to know

- **The October prototype's trail was amber, not red** (`research/ring-any-angle/proto-v2.html`). Built red, as Orb said today. One constant (`UiPlanetMap.TRAIL`) changes it.
- The enemy the computer drives is not on the map (section 3 of the feel page). With nobody playing, the first two fighters are.
- The land and cities are read from `SimField._F`, a private static of Simulation's. Read only; if it is renamed the script stops compiling, which is a loud failure.
- One new shader compiles the first time the map shows. Not warmed at boot (Rendering's list, if a hitch is seen).
- Not tried: Pile-On in a running game (the marks rule is unit-checked), a LAN match, the Windows program, a Steam Deck.
