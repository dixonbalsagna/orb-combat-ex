# Netcode's line for the meet trial row (Netcode, 2026-12-21)

**What it's for:** Tools' trial row `meet` (`docs/tools/pending/meet-row/`) turns `data/fight/meet.json` `enabled` on (ADR 0015 part 2, the projectiles: a body sent into a building glances, crashes through, embeds, bounces or stops). It also turns `data/biomes/brunt.json` `repeatMarks` from 0 to 2. The meet is a sim switch, so `net/tools/trial.gd` must turn it on for a trial match, or `trial-switches --check` fails ("meet: net/tools/trial.gd does not know it"). Simulation's projectiles are on main (bb8f21a64).

| Patch | Files | Applies on |
| :--- | :--- | :--- |
| `meet-trial.patch` | `net/tools/trial.gd`, `docs/net/trial-setup.md` | main bb8f21a64 **after** `docs/net/pending/walls-trial/` (the two rows land together: they edit the same two lines). 0 CR bytes |
| `meet-trial-alone.patch` | the same | main bb8f21a64 **without** `walls-trial`, if the meet goes first. 0 CR bytes |

With `wall-contact` too, `walls-trial`, then this, then `wall-contact` gives the same files as `walls-trial`, `wall-contact`, then this.

## The change

- **Per match, as the walls are.** `SETUP` gains `"meet": true`, and `PER_MATCH` gains `"meet": "meet"`.
- **Why per match:** `SimMeet.onFor(setup)` reads `setup.get("meet", the data's)` into `S.meetOn` at a match's head. A trial match therefore has the meet on whatever the data says, and the key is in its match key.
- **Builds that differ refuse each other:** `SimReplay.dataHash` folds `meet.json` in whenever the meet is on.
- **The Pile-On trial has it too:** `pileOnSetup` merges `SETUP`.
- **The row's second key** (`brunt.json` `repeatMarks`) has no setup key. So it is on only where the data has it: in Orb's state, and in CI's Orb's-state jobs. In main's data a trial match meets buildings with no repeat marks. The comment and `docs/net/trial-setup.md` say so.
- **Note for Simulation:** `fall_flight_check` and `horde_body_check` merge `NetTrial.SETUP` into their trial scenarios, so those play with the meet on too.

## Checked (scratch copies of main bb8f21a64 + Tools' `walls-row` and `meet-row` + `walls-trial` + this + `wall-contact`; one Godot at a time, below normal)

- **`trial-switches --check`:**
  - with both of Tools' rows: "53 row(s) fit this tree and Netcode's trial setup knows each";
  - with the meet row alone and `meet-trial-alone.patch`: 52 rows ok;
  - with the meet row and no line here: "meet: net/tools/trial.gd does not know it", FAILED.
- **Orb's state** (`orb-state.mjs`): 60 keys of 56 rows, 0 wrong; `meet.json` `enabled` true, `brunt.json` `repeatMarks` 2.

| Run | Main's data | Orb's state (meet on) |
| :--- | :--- | :--- |
| `rollback_check --setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120` | **PASS**, 120 comparisons | **PASS**, 120 comparisons |
| its negative control (`--ticks=600 --profiles=p120,far`) | PASS, 8 caught, 0 missed | |
| `rollback_check --setup=pileon` (the same line) | | **PASS**, 120 comparisons: 47 ballistic shots, 2 roof sends (1 into a house), 15 heap records laid |
| its negative control | | PASS, 8 caught, 0 missed |
| `desync_check --setup=trial --seeds=auto --ticks=720`, lan and p120 | **PASS** both, 5 runs, 11 checkpoints | |

Both imports were clean (0 script errors). Records are in `docs/net/runs/bb8f21a6/meet-trial/gates.txt`.

## Not shown
- `enet_check` (CI only).
- Whether a body met a building in the duel trial runs. The trial's world has no building across the fighters' line, so a duel's sends meet none.
- Whether the Pile-On's send into a house went through the meet. Today only the juggle calls `SimMeet.meet`; World's launched flight and Encounter's sends join later (Simulation's projectiles README). These runs count no meetings.
- The walls drift Simulation is fixing (`docs/net/pending/wall-contact/`) is not about the meet. `--setup=walls` waits for that fix.
