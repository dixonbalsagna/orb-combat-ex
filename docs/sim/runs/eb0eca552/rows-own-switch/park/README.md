# rows-own-switch: six check rows that assumed a switch was off

Simulation & Engine, 2026-12-12. Asked for by the EP after the [switches-on table](../../runs/a959d9817/switches-on/README.md): my Pile-On check rows that fail on Orb's next build though the game is right. Checks only: no sim code and no data change, so the golden can't move.

**Result: with the patch, all six rows pass on main's data and on Orb's full state.** Orb's full state is the 20 rows of `tools/trial-switches.json` plus the three that `--lan` adds.

| Patch | Files (all Simulation's) | sha1 |
|---|---|---|
| [rows-own-switch.patch](rows-own-switch.patch) | `sim/core/tools/`: `fall_flight_check.gd`, `horde_build_check.gd`, `horde_body_check.gd` | c779bd5e08e8cb4272899a6cdaf56a3ad9bc639f |

It is cut on `eb0eca552` and applies on `50c46fcdc` (no code in `sim`, `data`, `net`, `render` or `tools` differs between them). Apply it with `git -c core.autocrlf=false apply`. It needs no grant, and nothing has to land with it.

## The rows

| Check | Row | What it assumed | Now |
|---|---|---|---|
| fall_flight | the data's switch is off | the data is main's | replaced: a setup that says nothing follows the data's switch, off (5 slots) or on (9) |
| fall_flight | off: five slots | a setup with no word on flight means off | the check's setup says `"hordeFlight": false` |
| fall_flight | seed 31: the same hash every tick | the same | the same line |
| horde_build | the roof send off: seat 0 begins where it did | putting back the data's value turns the roof off | the row turns the roof off itself, then puts the data's value back |
| horde_build | the switch off: no horde state | a setup with no word on Pile-On means the classic two | the setup says `"horde": false` |
| horde_body | the trial switches on: every row | see below | the row asks for the Pile-On switches too |

**The sixth row is new.** The gate on Orb's full state found it; my table had missed it, because that tree left Pile-On off in the data. Row 3 of `horde_body_check` plays Pile-On but asked Netcode's trial helper for the one-on-one switches. The helper refuses that once the data itself says Pile-On. The row now calls `NetTrial.apply(true, true)`, which turns on the kept target, the roof send, the pack landing and the fall flight as well. So on main's data this row now tests more than it did: every refilled body has its full state with all four on (110 refills, 0 ticks short).

## Proof

Every run is in [gates.txt](../../runs/eb0eca552/rows-own-switch/gates.txt). Two Godot jobs at a time, below-normal priority.

| Run | Main's data | Orb's full state |
|---|---|---|
| the old rows | pass (CI) | horde_build 2 failed, fall_flight 3 failed, horde_body 1 failed |
| horde_build_check, with the patch | 0 failed | 0 failed |
| its negative control | passes | passes |
| fall_flight_check, with the patch | 0 failed | 0 failed |
| its negative control | passes | passes |
| horde_body_check, with the patch | 0 failed | 0 failed |
| horde_gates, jump row and its negative control | pass | pass |

Breaks made on purpose, to show that the changed rows can still fail:

| Break | Main's data | Orb's full state |
|---|---|---|
| a new match deaf to the data's flight switch | the new fall_flight row fails, and only it | the same |
| a switch in the trial list that the helper doesn't know | the horde_body row fails, and only it | the same |
| the old fault `horde_body_check` was written for (a refill with no flee state) | 5 rows fail | 5 rows fail |

The two horde_build rows need no break of their own: the old rows failing on Orb's full state shows they do fail when the switch they name is on.

Two-fighter ratchet 334 (as main), fighter-specific 0, determinism lint passes.

## Left alone

`fall_flight_check`'s "trial" scenario makes the same one-on-one call to the helper, but only prints its answer. On Orb's full state the log therefore carries a line that starts "trial switches: the trial setup doesn't know". It is noise: the switches all go on and the rows pass. Asking for the Pile-On switches there as well would change what that scenario plays, so I have not done it in this patch.
