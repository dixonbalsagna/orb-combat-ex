# fights-check: the two-fights check passes again, and sees more

Simulation & Engine, 2026-12-12. Asked for by the EP: `fights_check` was red on main (7 rows) when I ran it for cross-shot.

**The game is fine; the check was out of date.** It plays a match of two fights and a plain one-on-one with the same seed, and asks that fight 0 is the same as the one-on-one on every tick. Compared fairly, it is: over the whole run, on main's data and in Orb's full state.

| Patch | Files (all Simulation's) | sha1 |
|---|---|---|
| [fights-check.patch](fights-check.patch) | `sim/core/tools/fights_check.gd`, `docs/architecture/fight-swap.md` | 679caa2c99676db5ed261a13b0d501e23515fa2e |

Cut on `291d88a3e`. Test and doc only: no game code, no data, no golden. Apply with `git -c core.autocrlf=false apply`. No grant is needed for it; the CI step below is Tools'.

## Why it was red

**The two matches started in different places.** Since World's hovering start (`f91f9c826`, 2026-12-09), a one-on-one on a planet lifts the lower fighter level with the other. A match of two fights has no such start, so one of its fighters begins lower: by 173 units on planet 7 and 221 on planet 12. The flat world has no slope, so its rows stayed green.

## What changed in the check

1. **Same starting heights.** Fight 0 is given the one-on-one's.
2. **The whole run is compared.** The director's swing is on in the data now. It turns a one-on-one's line but rests while two fights are apart, so the old rows stopped comparing at the one-on-one's first turn, as early as tick 131 of 1,800. The swing is now forced off for the one-on-one and on for the two fights, and the rows run to the end.
3. **A tick compares everything the fight owns.** My first version compared only clocks, positions, health and ki, and **missed one of the breaks I put in on purpose**: two fights sharing one shot counter, which feeds the random spread of some shots. It now also compares shots, beams, mood, pauses, knock-outs, water and tallies.
4. **A new row checks every field directly.** It marks all 20 fields of a fight's record, changes fights, and asks that each went with its fight. A field added later is covered by itself.
5. **`--ci`, a short run.** One seed, the flat world and planet 7, 900 ticks, one rollback.
6. **The negative control** also plants a wrong shot number.

No row was loosened. One is gone: the old "swing switch on" row, because every comparison now runs that way.

## Gates

Fresh trees of `291d88a3e` with this patch; Orb's full state by `tools/orb-state.mjs`. Two Godot jobs at a time, below-normal priority, on a PC other sessions were using. After the gate I only refreshed old numbers in the note; `fights_check.gd` is byte for byte the gated one. Every run is in [gates.txt](../../runs/291d88a3e/fights-check/gates.txt).

| Run | Main's data | Orb's full state |
|---|---|---|
| `--ci` | 0 failed, 57 s | 0 failed, 63 s |
| full (3 worlds, 3 seeds, 1,800 ticks) | 0 failed, 302 s | 0 failed, 326 s |
| `--long` (3,600 ticks) | 0 failed, 357 s | not run |
| negative control | passes | passes |
| break: the shot counter not swapped | caught, 4 rows | caught, 4 rows |
| break: the line doesn't rest while the fights are apart | caught, 6 rows | caught, 6 rows |

**Each of the 20 fields left out of the swap, one at a time:**
- The new direct row fails for all 20 and names the field (run in Orb's full state; it reads no switch).
- The short comparison alone catches 14 on main's data and 13 in Orb's full state. It can't see `dt`, `game`, `cata`, `epoch`, `popHist` and `aftermathJobs` (and `beams` in Orb's full state), because nothing happens in them in 15 seconds. That is why the direct row exists.

Determinism lint passes; the two-fighter ratchet is 334 (as main), fighter-specific 0.

## CI: yes

**`--ci` and the negative control, in the `godot-sim` job, beside Cross check.** The job last measured 19 minutes of its budget of 30. `--ci` took 57 s here with planet 7 built from nothing (about 15 s of it); the control took 14 s.

It runs nowhere today, so it stayed red until I happened to run it for another park on 12 December, three days after the commit that I think turned it red (I didn't run older versions to prove the day).

```yaml
      - name: Fights check (two fights on one line; each is the one-on-one of its seed while they are apart, every field goes with its fight, a rollback across holds; short run)
        run: 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/fights_check.gd -- --ci'
      - name: Fights check, negative control (a draw from the wrong stream and a wrong shot number must be seen)
        run: 'node tools/gate.mjs -- "$GODOT" --headless --path . --script res://sim/core/tools/fights_check.gd -- --negative-control'
```

The full run (about 5 minutes) is for a change to `stage.gd` or `cross.gd`, by hand. I wouldn't add it to the Orb's-state jobs: `orb-state-b` is expected at 25 of 30.

## For later

- **Should each pair in a 2v2 start level too?** Today all four start on the ground, so a pair on a slope opens further apart than a one-on-one does. World's and Game Design's call when 2v2 is built. No menu path in Orb's build `50c46fcd` starts two fights, so nobody meets it now.
