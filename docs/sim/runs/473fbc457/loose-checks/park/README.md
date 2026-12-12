# loose-checks: three of Simulation's checks that ran nowhere

Simulation & Engine, 2026-12-12. The EP's brief: run `ceil_check`, `coop_check` and `loop_check` on main's data and in Orb's full state, class the red rows, give a verdict on each, repair what's stale, and rename `coop_check`.

**No fault in the game. All three go to CI, about 3 minutes together with their controls.** Every red row was the check's own. The worst was `ceil_check`: it was green on both, but two parts of it had stopped testing anything.

| Patch | Files (all Simulation's) | sha1 |
|---|---|---|
| [loose-checks.patch](loose-checks.patch) | `sim/core/tools/`: `ceil_check.gd`, `loop_check.gd`, `coop_check.gd` renamed `cross_rules_check.gd` (and its `.uid`); one comment in `sim/core/cross.gd`; `docs/architecture/cross-fights.md` | 119c584ae7b98a6cf14515b598cb90e9f7c96342 |

Cut on `473fbc457`. No rule, number or data changes, so the golden can't move. Apply with `git -c core.autocrlf=false apply`. No grant is needed for it.

## Verdicts

| Check | What it guards | Verdict | Why | Time here: check, control |
|---|---|---|---|---|
| `ceil_check` | The height table the launch planner skips ground reads with | **CI** | Two PCs fill the table at different speeds, so a wrong number in it would part two online players. `field_static_check` covers levelled craters; only this one walks fights, turned lines and rims, and compares the flights | 31 s, 15 s |
| `cross_rules_check` (was `coop_check`) | The rules of a two-fight match: blows from outside by the setup, one shared time limit, each fight's event list shown once | **CI** | Only it tests that both fights reach the time limit on one tick, that the setup's switch works both ways, and that no event is shown twice. Audio's check of the same name hid that it never ran | 44 s, 45 s |
| `loop_check` | The flight strike's loop over or under the enemy | **CI** | The move is on in the game. Encounter's `flight_strike_check` covers where its blow lands and where it ends, and leaves the way round to this one: the step, the ground, the circle, following him, a rollback | 21 s, 22 s |

None is gate only, and none is retired.

## What was red, and why

| Check | Main's data, as it was | Orb's full state, as it was | Class |
|---|---|---|---|
| `loop_check` | 4 rows | 9 rows | stale |
| `coop_check` | 0 | 0 | green |
| `ceil_check` | 0 | 0 | green, but hollow in two places |
| `ceil_check --negative-control` | 1 row | 1 row | stale |

The other two negative controls passed on both.

**`loop_check`: its "flat" world had become a hill.** It names no world, and since a match that names none plays a planet, it has been playing on a steep slope of planet 7.
- It read the ground under the end of the loop, not under its lowest point, so it wanted him 0.6 bh below the ground there.
- It started the mover inside the hill, 2.7 bh under. The "3.8 bh in a tick" it complained of was the game lifting him out.

**`ceil_check`: its crater rows compared nothing.** Crater floors are levelled now (`craters.json` `globe.flatten`), and the table says nothing near a levelled crater, as it should. So "true after a rim" had nothing near the rim to test, and "the rims lift it" passed because no answer counts as infinitely high. The negative control saw it and nobody ran it.

**`ceil_check`: its "the table changes nothing in a match" row couldn't fail.** I made the table lie by a million units, and the match it plays ended on the same hash.

**`ceil_check` in Orb's full state had been playing Pile-On,** as it names no mode: its fights dug no crater in 2,400 ticks on either planet.

## The repairs

- **`ceil_check`** names its mode. Its crater rows run twice: with floors not levelled (the rims must lift the bound), and levelled (it must say nothing there). The match-hash row is now the direct question: 1,536 predicted flights on two planets, clean and over craters, each the same with the table and without it. A row asks that its fights dig. It went from 77 s to 31 s.
- **`loop_check`** names the hand-made flat world, starts the mover over his own ground, and reads the ground where the loop is lowest. New: 64 loops between fighters standing on a planet's slopes, up to 9.5 bh apart in height. It also says the travel limit is the creative rulebook's now, not Legal's.
- **`cross_rules_check`** changed only its name and its verdict word (`CROSSRULES`).

No row was loosened. Two rows are gone: the match hash, replaced as above, and the rollback that went with it (it read the same match, so it couldn't see the table either; the crater rows restore a snapshot and ask the table).

## Gates

Fresh trees of `473fbc457` with the patch; Orb's full state by `tools/orb-state.mjs`. One Godot process, below normal. Every run is in [gates.txt](../../runs/473fbc457/loose-checks/gates.txt).

| Run | Main's data | Orb's full state |
|---|---|---|
| `ceil_check`, its control | 0 failed, passes | 0 failed, passes |
| `cross_rules_check`, its control | 0 failed, passes | 0 failed, passes |
| `loop_check`, its control | 0 failed, passes | 0 failed, passes |

| Break planted in the game (main's data) | Caught by |
|---|---|
| the table 1,500 too low | `ceil_check`, 22 rows |
| crater rims forgotten | `ceil_check`, 5 rows |
| the table speaks over levelled floors | `ceil_check`, 1 row: the silence itself (`field_static_check`, in CI, walks the ground there) |
| a loop not held up by the ground | `loop_check`, 1 row, the new slopes |
| the travel limit dropped | `loop_check`, 2 rows |

Determinism lint passes; two-fighter ratchet 334 (as main), fighter-specific 0.

## For Tools: CI

**`godot-parity-b`**, which last measured 16.4 of its 30 minutes. `godot-sim` would fit too, but takes `fights_check` first. I'd run them on main's data only: they set their own mode, world and switches, and Orb's state adds nothing they read.

```yaml
      - name: Ceiling check (the launch planner's height table is never under the ground, and every predicted flight is the same with it and without it; planets 7 and 12)
        run: 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/ceil_check.gd'
      - name: Ceiling check, negative control (forgotten rims, a cut table and dropped records must be seen)
        run: 'node tools/gate.mjs -- "$GODOT" --headless --path . --script res://sim/core/tools/ceil_check.gd -- --negative-control'
      - name: Cross rules check (a two-fight match's own switches, its time cap on one clock, each fight's events shown once)
        run: 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/cross_rules_check.gd'
      - name: Cross rules check, negative control (three deliberate breaks must be caught)
        run: 'node tools/gate.mjs -- "$GODOT" --headless --path . --script res://sim/core/tools/cross_rules_check.gd -- --negative-control'
      - name: Loop check (the flight strike's arc, over and under, flat and on slopes; its ticks, its step, the ground, a rollback)
        run: 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/loop_check.gd'
      - name: Loop check, negative control (a loop with no half circle must be seen)
        run: 'node tools/gate.mjs -- "$GODOT" --headless --path . --script res://sim/core/tools/loop_check.gd -- --negative-control'
```

`docs/tools/check-scripts.md` is written by Tools' script, so the new name shows there when it's next run. With these in, `unreviewedMax` can go down by 3.

## One thing to know, not a fault

**On a steep hill the loop could pass 3 bh in a tick if someone set it to a few ticks.** The limit is worked out on the straight path, and the ground can bend it: 3.46 bh at worst in 1,440 loops on planets 7 and 12. With the game's own 24 ticks the longest step was 1.32 bh, so nobody can meet it today. It matters only if Game Design shortens the arc to about 6 ticks.
