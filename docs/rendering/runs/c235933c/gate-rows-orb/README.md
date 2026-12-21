# gate-rows-orb (Rendering, 2026-12-20): four render gates set right for Orb's state

The EP's triage: `seam_sweep`, `rebake_reach_check` and `dev_keys_check` failed in Orb's state on main. None is a fault in the game.
- **The sweep's cause** (found by Animation): it started a match naming no mode, and in Orb's state such a match plays a Pile-On. Both fighters then read as away and their views are never moved, so its rows measured fighters that weren't drawn.
- **`determinism`** started its matches the same way: in Orb's state it was checking a Pile-On, not the one-on-one it means.

Four check files of mine, on today's HEAD:

    git -c core.autocrlf=false apply docs/rendering/pending/gate-rows-orb/gate-rows-orb.patch

## The changes

1. **A one-on-one named** (`seam_sweep`, `dev_keys_check`, `determinism`).
   - Each starts its matches with the game's own setup and `"horde": false` (a `_duel(seed)` helper, as anim_check's `_sm` and props_check already do).
   - **`determinism`:** its two-fight setup, and the setup it starts the sim alone from, name it too, so the rendered run and the sim alone play the same match.
   - **`--intro` runs** use the game's own path, which already names the mode, and were right.
   - **On main's data nothing changes:** a match naming no mode is a one-on-one there.
2. **`dev_keys_check`, F6:** while the ground draws its own cracks (`ground_cracks`, on in Orb's state), VfxHub keeps its own crack sets off, F6 included. So the row expects F6 to change nothing then, and to flip VFX's cracks as before otherwise.
3. **`rebake_reach_check`, the scorch:**
   - **Why:** with World's cut-only craters on (`globe.cutOnly`, on in Orb's state), a scorch moves no ground.
   - **Confirmed:** cut-only off, the scorch's tiles are stored again and the row passes; ground scars off instead, it still fails.
   - **Now:** the row expects a scorch, like a crack, to store no tile then. The header says so for the negative control, which fails one row fewer in Orb's state (13 against 14).

## Checked (HEAD, main's data and Orb's state by `tools/orb-state.mjs`)

| Check | Main's data | Orb's state |
| :--- | :--- | :--- |
| seam_sweep --size=1280x720 | passed | passed (mapping 0.0003 px, ground under a fighter 0.008 units) |
| dev_keys_check | 76 rows, 0 failed | 76 rows, 0 failed |
| rebake_reach_check | 0 failed (negative control: 14 fail) | 0 failed (negative control: 13 fail) |
| determinism | passed | passed (60 Hz, 144 Hz, jitter: the same as the sim alone) |
| determinism --intro --seeds=2 --ticks=900 | passed | passed |

0 script errors; CI's data job 41 of 41.

## Gates that start a match naming no mode (the EP's ask)

`render/tools/`: `seam_sweep`, `dev_keys_check` and `determinism` (fixed here). The rest that do are shot tools, not gates: `b1_strip`, `b3_strip`, `cool_shots`, `cue_sheet`, `flash_sheet`, `lanes_shots`, `shots`. `outline_check`, `props_check` and `pane_check` already name it.
