# s452 network failures: the diagnosis (Netcode, 2026-11-28)

The EP's gate s452 (the wave 1 beam batch) failed network rows that pass on main. Trees: scratch copies of main 22a1f0af (docs only past ba48d921), with the s452 parks applied in the EP's order:
- `tm`: main;
- `tg`: + grab-charge (its diff and two grants);
- `tb`: + beam-trial (its diff and three grants);
- `tf`: the whole batch, through VFX.

Every run went through `tools/godot-run.sh --fresh`, headless, below normal, at most three at once.

## Results

| Row | main | + grab-charge | + beam-trial | whole batch | + grab-charge, fixed |
|---|---|---|---|---|---|
| `rollback_check --seeds=1 --ticks=1200 --delay=auto` | PASS, objects 1724 to 1740 | FAIL, leak 7869 | FAIL, leak 7869 | (EP: leak 7869) | PASS, 1724 to 1740 |
| `rollback_check --ai --seeds=1 --ticks=600 --profiles=lan,p120,far` | (CI: PASS) | | FAIL, leak 7862 | (EP: exit 1) | PASS, 1724 to 1739 |
| `desync_check --setup=field --seeds=1,2 --ticks=600 --profiles=lan,p120` | (CI: PASS) | | FAIL, leak 7977 (36 of 36 checkpoints matched) | FAIL, leak 7977 | PASS, 1737 to 1738 |
| the same, `--negative-control` | PASS, 19 caught, 0 missed | | PASS, 19 caught, 0 missed | (EP: exit 0) | |
| `--ai` with grab-charge forced on (probe: `DirInterrupt.setGrabChargeForce(1)`, `outlivesBrawl` true) | | | | | PASS, 3600 digest comparisons, 1724 to 1739 |

**The hash and digest comparisons pass everywhere.** Each failure is only the object count at the end.

**The marks-blind and floor-blind lines are passing lines.** "caught ... divergence missed" means the blinded digest missed the break, as the control requires. The EP's gate writes both rows of a pair to one log file. So the field row's log showed its negative control (exit 0), while the exit 1 was the positive row's leak.

## The cause

`sim/director/brawl.gd`, from grab-charge.diff:
- `gcBy(S, f)` stores the state and the fighter in static variables (`_gcByS = S`, `_gcByF = f`).
- It runs on every brawl ended by a fighter's own action (a flight strike, a boost-away, a burst, a Driver), whether grab-charge is on or off.
- The last state stays alive after its session is disposed: about 7,900 objects, one match state.
- Rows whose matches have no such brawl end don't see it.

**The fix tested:** the three statics hold `S.get_instance_id()` and `f.get_instance_id()` (ints), and `_gcCarry` compares the ids. All three failing rows pass with it, with the object count back to main's.

**A latent risk, not seen:** a rollback restores the state into the same object, so after a re-run of a tick the id and the tick match again. Suppose a mispredicted run of tick T called `gcBy` and the corrected run doesn't. Then `_gcCarry` in the corrected run still reads "his own doing" from the stale value. That matters only with grab-charge on. The forced-on `--ai` probe saw no mismatch in 3600 comparisons; I didn't count how often the case arose. A guard: clear the value where it is used (each `gcBy` caller clears it after the brawl's end call), or keep it in the state.
