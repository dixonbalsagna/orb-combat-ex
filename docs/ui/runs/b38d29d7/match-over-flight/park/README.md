# Park: match-over-flight (UI & UX, 2026-12-11)

The whole match's flight on the match-over card: a card **Where you flew** on the right, two still globes (the side you ended on, and the far side). Described in `docs/ui/planet-map.md` section 5 (in the patch). Only `ui/`, `docs/ui/` and a pseudo copy.

**Switched off** (`planet_map_over`, new, in `ui/data/features.json`). It shows only with `planet_map` on too (`--feature planet_map=on --feature planet_map_over=on` for a build).

## Apply

```
git apply docs/ui/pending/match-over-flight/match-over-flight.patch
python ui/tools/strings_inventory.py > docs/ui/strings.md
```

`strings.md` is left out of the patch because one new word renumbers the whole table. Write it with LF line endings (Windows Python writes CRLF).

Built on main `b38d29d7e`; applies on `0ca12f322`.

## Checks

| Check | Result |
| :--- | :--- |
| `hud_check` | 9020 checks, 0 failed, no script errors |
| `text_size_check` | 2702, 0 failed |
| `determinism.gd -- --intro --seeds=2 --ticks=900` | passed, with the switches off and on |
| `content-screen`, `validate.js`, `pseudo --check` | exit 0; 0 errors; current |
| Golden | not run: nothing under `sim/` or `data/` is touched |
| Flash clips | not run: they never open a match-over card; the new card slides in once with the rest and stands still |

## Pictures

Before and after of the same posed match are **not** in the repo (they show fighters). A scratch-only hook flew both bodies round the planet and opened the card without waiting for a knock-out. Both are in the session's scratch folder, named in the report.

## New words (for Legal)

- **"Where you flew"** (drawn in capitals, like "This match").

## Things to know

- The card can hide a fighter standing in the right half of the picture. In the after still it hides one.
- On a match-over card with the map, the match's facts stand under the right-hand plate instead of mid-screen.
- Not tried: a real knock-out in a running game, a network match, the Windows program, a Deck.
