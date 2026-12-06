# Golden window 7 (Simulation, 2026-12-05)

**For the EP's landing of window 7.** Game Design's ruling: `docs/design/rulings-2026-12-05.md`.

## Window 7 as it lands: no golden step

Window 7 is **Game Design's `medium-brink.patch` plus Encounter's `w7-brink-note.patch`**. The EP took `mood-decay.patch` out after the read below.

| # | Patch | File (owner) | sha1 |
| ---: | :--- | :--- | :--- |
| 1 | `docs/design/pending/w7-medium-length/medium-brink.patch` | `data/director/ai.json` (Encounter; Game Design's park; Encounter confirmed it) | 79648edd |
| 2 | `docs/director/pending/w7-brink-note/w7-brink-note.patch` (after 1) | `data/director/ai.json` (Encounter), the `_brinkHunt` note | 897e3cd9 |

- Both apply in this order on main 550f86d7 with `git -c core.autocrlf=false apply`. Neither has CRLF.
- **No golden step.**

**What was run** (records in `records/recut/`):
- an export of main 550f86d7 plus both patches;
- the tree's own `godot-run.sh`, headless, below-normal priority;
- a new data folder per run.

| Run | Result |
| :--- | :--- |
| the golden | **main's file to the byte**, sha256 `2d3a2e23…`: 9 matches, 166,856 ticks |
| parity through `tools/gate.mjs`, main's golden in place | **exit 0, 89 rows, 0 FAIL, the golden check passed** |
| World's `craters_check` | **passes** (see the note below) |
| `node tools/validate.js` | 344 files, 0 errors (the 2 usual warnings) |

- **The note patch moves nothing.** It changes a JSON note, which `DirData.dataHash` folds in, and the golden doesn't read that hash. The golden reads `SimMood`, `SimPause`, `SimIntro`, `SimShots` and `FighterData`'s hashes (`golden_recipes.gd`).
- **Medium-brink moves nothing in the golden either.** No golden match reaches Medium's brink hunt. Main + medium-brink alone gives main's file to the byte (`records/decay4/attribution/gold_att_p1.txt`).

### The lengths on that tree

- **The read:** QA's `qa/godot/wave_read.gd`, computer against computer.
- **The seeds:** 1001 to 1012 in both seatings, 24 a cell.
- **The arms:** the six trial switches off, and on with `tools/trial-switches.mjs`'s `applyRows`.
- **The quantiles and mood shares:** worked out the way `qa/wave-read.js` does them (`records/scripts/len7.js.txt`).

| Cell | Window 6 (main): median / p10, s | Window 7: median / p10, s | Mood calm / tense / frenzied %, window 7 (window 6) |
| :--- | :--- | :--- | :--- |
| Medium, switches off | 363 / 314 | **367 / 305** | 44.3 / 46.8 / 8.9 (44.1 / 47.5 / 8.4) |
| Medium, switches on | 343 / 278 | **342 / 285** | 42.9 / 44.6 / 12.6 (44.4 / 44.1 / 11.5) |
| Hard, switches off | 462 / 398 | **462 / 398**: the same 24 matches, match for match | |
| Hard, switches on | 477 / 427 | **477 / 427**: the same 24 matches, match for match | |

- No match reached the time cap.
- **Hard doesn't move:** medium-brink is Medium's data, and a Hard read's computers never read it.
- **Medium switches on stays short:** its median is 342 against the 360 band. The ruling's next lever for that arm is the climb.

## Why `mood-decay.patch` came out (records in `records/decay4/`)

The first window 7 tree had both of Game Design's patches.

**The certification got this far:**
- the golden: sha256 `553e05e9…`, the same file from a cold and a warm run;
- parity: 89 rows, 0 FAIL;
- Rendering's 15: all pass.
- **Every golden move came from `mood-decay`:** main + mood-decay alone gives `553e05e9…` to the byte.
  - What moves: `mood`, `fightHash` and `introComposed`, and every match's state from tick 120 or 360.
  - What doesn't: no match changes its tick count.

**The mood shares are what stopped it.** Decay 4 overshoots the bands by a long way:

| Cell | Window 6 (main) | Decay 4 |
| :--- | :--- | :--- |
| Medium, switches off | 44.1 / 47.5 / 8.4 | 22.8 / 44.8 / **32.4** |
| Medium, switches on | 44.4 / 44.1 / 11.5 | 24.1 / **38.1** / **37.8** |
| Hard, switches off | 34.4 / 51.4 / 14.2 | 19.7 / 42.4 / 37.9 |

The rows bind at Medium: Calm 20 to 40, Tense 40 to 65, Frenzied 5 to 20.

- **The decay is a whole number of mood units a tick** (`sim/core/mood.gd` reads it as an int), so 4 is the only step between 5 and 3.
- **Nothing in the game reads the mood's `aggression` or band:**
  - `S.mood.aggression` and `band` are hashed into the state (`sim/core/hash.gd`), so the golden moves.
  - No director, render, audio or UI code reads them.
  - That's why Hard's 24 matches had the same lengths, match for match, under decay 4.
  - It also holds for a band edge: a change there moves the golden and the mood shares, and no fight.

**Stopped on the EP's word:** World's checks (12 run, then stopped), rollback and desync, and the extra CI rows.

**`craters_check` on that tree:** it printed no output and no verdict, so the script never started its checks. It passes on window 7's tree.

## The mood-share method (for Game Design's next lever)

- **The runs:** `records/scripts/wave.sh.txt`, QA's `wave_read.gd` run 12 from seed 1001 per seating.
- **The table:** `node len7.js <folder>=<label>[=<trees>[=<levels>]]...` prints the length quantiles and the mood shares per cell.
  - The shares sum each match's ticks in calm, tense and frenzied, as `wave-read.js`'s MOOD row does.
  - `wave_read.gd` counts the band on the mood's own ticks.

## Records

- `recut/`: window 7's golden log, parity, `craters_check`, the lane logs, and the WAVE lines by run in `in-window/`.
- `decay4/`:
  - the golden logs (cold, warm) and `moves_vs_main.txt`;
  - parity and `render15.log`;
  - `attribution/`: main + each patch alone;
  - `in-window/`: the WAVE lines (the stopped Hard switches-on run is left out);
  - `node/`: validate, the lint, the ratchet (364 against 365), QA's suite and the JS core, all exit 0.
- `scripts/`: the runners and `len7.js`, as `.txt`.
