# Tense line 1600: a stopped read, kept for reference (Simulation, 2026-12-05)

- **The lever:** Game Design's `mood.json` `bands.tense` 1800 → 1600 (`docs/design/rulings-2026-12-05.md`), on window 7's tree (main 550f86d7 + medium-brink + w7-brink-note).
- **Dropped:** Game Design dropped it as a relabel not worth a golden move, and the EP stopped the read. Two of its six runs had finished.

## The golden: it moves

sha256 `add034bf…`, from one run (`records/golden-moves-vs-main.txt`).

- **What moves:** `mood` and `fightHash`, all 9 matches from their first band crossing (ticks 1,920 to 6,000), and replay seed 12.
- **What doesn't:** no tick count, no final state, the planet match and replay seed 11.
- **Why:** the band is hashed into the state, but nothing in the game reads it (see `../window7/README.md`).

## The two runs that finished

- **The read:** QA's `wave_read.gd`, seeds 1001 to 1012, default seating only, switches off.
- **Compared against:** window 7's runs on the same seeds and seating.

| Cell | Window 7 (tense 1800): calm / tense / frenzied % | Tense 1600 |
| :--- | :--- | :--- |
| Medium, switches off | 46.3 / 44.4 / 9.2 | 44.1 / 46.6 / 9.2 |
| Hard, switches off | 35.1 / 51.6 / 13.3 | 32.7 / 54.0 / 13.3 |

- **Calm fell about 2 points, not the 5 to 7 the ruling expected.** Only a little of the fight's mood sits between 1600 and 1800.
- **Frenzied stays where it was,** as the ruling said.
- **The lengths are the same, match for match:** 360 / 305 s Medium, 449 / 399 s Hard on this seating.
- **This is 12 matches a cell, one seating:** a pointer, not a read.

## Records

- `records/in-window/`: the two finished runs' WAVE lines.
- `records/compare/`: window 7's matching runs.
- `records/mood-table.md`, `records/golden.txt`, `records/lanes.txt`.

The method and `len7.js` are in `../window7/records/scripts/`.
