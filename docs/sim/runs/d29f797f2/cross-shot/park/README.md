# cross-shot: a shot fired into the other fight, with ballistic shots on

Simulation & Engine, 2026-12-12. Asked for by the EP after Audio's `coop_check` hit it in Orb's full state.

**The fault:** in a match of two fights with ballistic shots on, a shot fired at an enemy of the other fight was never made. The press did nothing and cost no ki. `SimCross.fireAt` asked for the shot's speed with the other fight's record (`SimState.Fight`) where `SimShots.balSpeed` takes the match (`SimState`), so the engine stopped there.

**Nobody can meet it in Orb's current build (`50c46fcd`).** No menu path starts a match of two fights (below).

| Patch | Files (all Simulation's) | Needed? | sha1 |
|---|---|---|---|
| [cross-shot.patch](cross-shot.patch) | `sim/core/cross.gd`, `sim/core/tools/cross_check.gd`, `docs/architecture/cross-fights.md` | yes | fc083af3c57b1cd5294731e79aa9ac2d06aeb6e7 |
| [two-fight-checks.patch](two-fight-checks.patch) | `sim/core/tools/`: `coop_check.gd`, `cross_end_check.gd`, `fights_check.gd`, `two_states_check.gd` | optional | cdde466e34c02f982c8b6ba769fa1f6a1e978aeb |

They are cut on `d29f797f2` and apply on `550a57b50` (no code in `sim`, `data` or `net` differs between them). Apply with `git -c core.autocrlf=false apply`, in either order. No grant is needed.

## The cause

- **The switch is `ballistic_shots`, not `beam_trial`.** With only the ballistic model forced on, on main's data, every shot fired across fails. With the whole trial state on and only the ballistic model off, none does.
- **It is not only rows with `overFlat` above 0.** The engine refuses the argument before it reads the row, so the shard and the lob (no `overFlat`) failed too.
- It came in with the ballistic shots on 2026-11-28 (`622f7c09f`).

## The fix

`fireAt` now passes `S`. That is right for either fight:
- **The flat-out base is the match's** (`S.powerFlat`, from the setup's slider). Only `S` holds it, and changing fights never swaps it.
- **The level and the speed stat are the shooter's own**, read from his body, not from a fight.
- **`S.stage.cur` is the shooter's fight at that moment:** the director calls `fireAt` from his own fight's tick. `balSpeed` doesn't read it, and the rows fire from fight 0 and from fight 1.

The two variables in `cross.gd` that hold a fight's record now say so (`var r: SimState.Fight`). With that type, the old line no longer compiles: `argument 1 should be "SimState" but is "Fight"`.

## The sweep: no other call does this

- **By reading, with a script:** 1,004 script files and 13,932 functions, following every name that can hold a fight's record. This was the only one handed to something that takes a `SimState`, and no code reads a field that the record doesn't have ([sweep.txt](../../runs/d29f797f2/cross-shot/sweep.txt)). Its limit: a call whose arguments run over several lines isn't followed.
- **By running, in Orb's full state with the fix:** every check that plays two fights, with no script error in any.

## The rows

`cross_check` now forces ballistic shots off for its old rows and on for the new ones, whatever the data says. It also names its mode: its setups left that out, so in Orb's full state it had been playing Pile-On.

| New rows, ballistic on | On today's code |
|---|---|
| bolt, shard, arc, charged and lob fired across, from either fight, at tier 1 and 4, clean and guarded: made, at the speed and with the life his own shots have, landing on the same tick for the same damage | fail |
| bolt, arc and charged: faster at tier 4 than at tier 1 | fail |
| his own press, light and held heavy: the shot is made across, lands, and is paid for | fail |
| a perfect block of one; a building or the ground met by one; a rollback across one on its way; four computer fighters firing across | fail |
| the same five kinds **going over** (fired in his own fight, meeting the other fight's enemy), a held fight, a partner, a mine's blast | pass: that path never had the fault |

105 rows fail on today's code on main's data, with 57 script errors. With the fix, 0 fail.

## Gates

Every run is in [gates.txt](../../runs/d29f797f2/cross-shot/gates.txt). Two Godot jobs at a time, below-normal priority.

| Check | Main's data | Orb's full state |
|---|---|---|
| cross_check, and its negative control | 0 failed, passes | 0 failed, passes |
| cross_end_check, coop_check, and their negative controls | 0 failed, pass | 0 failed, pass (cross_end's control ran before its last edit, and wasn't re-run) |
| two-fight rollback: the CI row, its negative control, the trade row | pass | pass |
| golden | ad8cf006, byte for byte main's | not run |
| parity.gd, ballistic_check, two_states_check | pass | not run |
| ratchets | two-fighter 334 (as main), fighter-specific 0, determinism lint passes | |

## Can a player reach it in `50c46fcd`? No

- A match has two fights only if its setup says `"fights": 2`. Only `NetLan.SETUP2` and `SETUP2X` say so, and only the arguments `--lan-2v2` and `--lan-2v2-together` pick them.
- The game's network link never passes those arguments on (`net/lan_link.gd`, `_newLan`). The menu's network match comes from `main.gd`'s `lan_match`, which names no fights. A joining PC plays the host's setup, which the same menu made.
- They are read only by Netcode's test tools, which the build leaves out.

It would have met the first build that offers 2v2 with ballistic shots on.

## The optional patch

My other two-fight checks left out the mode as well, so in Orb's full state they played Pile-On. The patch names it. `cross_end_check`'s rejoin row also fires a bolt and expects it to arrive however far it has to go, which is only true with ballistic shots off, so that row now turns them off.

## Red before this, and not caused by it

- **`fights_check` (mine, not in CI): 7 rows fail on main as it is.** On a planet, a one-on-one starts both fighters at one height and a match of two fights doesn't, so "fight 0 is the same as the one-on-one" is false from the first tick. The flat-world rows pass. The comparison is out of date; I have not changed it.
- **`outside_check` (Encounter's, not in CI): "a blow from outside lands on a man in a trade of his own"** fails on main's data too. Its setups also leave out the mode, so in Orb's full state it plays Pile-On. With the mode named in my scratch copy, its "blast press with his focus across" row fails on today's code and passes with this fix.
- **Audio's `coop_check`: 4 rows** fail in Orb's full state with and without the fix, with no script error left after it. That was on `d29f797f2`; Audio's `7f6ee8df1` came later and I have not run it.
