# Parked: a person on the brink holds on as often as the computer does

Encounter, 2026-12-13, on `9131e2978`. Game Design's ruling: [rulings-2026-12-13.md](../../../design/rulings-2026-12-13.md) section 2.

**While a finisher plays, your presses no longer count for or against you, and you hold on 35 times in 100.** That's what the computer averages. Until now a person who did nothing, or who mashed, held on 8 times in 100, because of a timing test nothing on the screen mentioned.

    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/brink-fair/brink-fair.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/brink-fair/grant-combat.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/brink-fair/grant-tools.patch

**All three land in one commit.** The schema asks for the new data, and the check reads it.

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `brink-fair.patch` | Encounter | `sim/director/exchange.gd`, the new `brink_fair_check`, its row in `director-checks.json`, and the note on the 30 September plan |
| `grant-combat.patch` | **Combat** | `data/combat/finishers.json`: `contest.struggle.person` |
| `grant-tools.patch` | **Tools** | `combat-finishers.schema.json`, and three invalid cases in `tools/fixtures/cases.json` |

It touches no file of [stick-charge](../stick-charge/)'s. It shares `director-checks.json` with [planner-cost](../planner-cost/), in another place in the file, so either order applies. The counts in the checks' README are planner-cost's, and they'll be one short once this lands. I'll put that right in my next park.

**On by default, on main and in Orb's builds.** It's data, not a switch: `"scored": true` is the old rule.

## The rule

`"person": { "scored": false, "chance": 0.35 }`

- **A person's presses aren't read or announced** while the contest is open.
- **The same things still take from the chance:** the time past 6:00, each Rally, the winner's flow, the flee rules and the time cap. Still one draw.
- **The computer's side isn't touched.**

## Who counts as a person, over a network

**A person is a fighter the sim's own computer isn't playing,** read as the contest opens and kept for that contest.

- **Both PCs know it the same way.** It's in the match's state and its hash. It comes from the setup both PCs agree on before the match.
- **If a player leaves,** the computer takes the slot on a tick that's in every packet, so both PCs switch together. A contest already open stays the person's.
- A computer that plays by sending button presses over the network (only the net checks do that) counts as a person, on both sides.

## The proof

| 200 staged contests each | Old rule | New rule |
| :--- | ---: | ---: |
| A person who does nothing | 10% | **29.5%** |
| A person who mashes | 10% | **29.5%** |
| A person who hits every beat | 49% | **29.5%** |

The old rule's column is 80 contests each. The new rule's chance is exactly 0.35 in every one. 59 of 200 is the luck of these draws, and an earlier deal of 200 gave 70. It's the same 59 contests whatever the person presses, so a press changes nothing.

- **The computer:** 80 contests, the same under either rule, to the hash.
- **Computer against computer, old code against new:** 6 matches played to the K.O., with 10 contests in them, and 8 more of two minutes on three planets. The same hash every 5 seconds. **The golden didn't move** and `parity.gd` is clean.
- **Rollback:** 4 contests between two PCs at a 160 ms ping, with the one on the brink mashing. 154 rollbacks landed inside an open contest. Both PCs end exactly as a straight run of the same presses does. So does one where the player leaves mid-contest.
- **The control:** with the old rule on one PC only, 4 of 4 part.

**Four faults put back, all noticed:** presses still read and announced; who is a person asked again as the contest ends; the computer given the person's chance; the time's tilt left out.

`brink_fair_check` takes about two minutes. It's in `director-checks.json` as `keep`, so the CI steps that are already there run it.

## Gates

All clean. On main's data: `parity` and the golden, `two_states`, `brink_act`, `flee`, `fights`, `cross_end`, `replay_xproc`, `load_split`, `flee_brink`, `match_end`, `ending`, `push_mode`, `horde_lone`, `determinism`, rollback (default, takeover, AI) and desync (trial). In Orb's full state: `brink_fair`, `ending`, `horde_lone`, and rollback in Pile-On. `validate.js` and its self-test pass, with the three new invalid cases.

The runs are in [runs.md](../../runs/9131e297/brink-fair/runs.md).

## Good to know

- **An old saved replay won't play back** after this, as after any data change. The replay's header carries the data's hash. Accepted, per the EP.
- **QA's scripted mashers** live longer on the brink now, so their rows need reading again. The ruling asks for that.
- The unused events `struggle_open` and `struggle_pulse` stay unsent. The plan of 30 September now says they aren't wanted for now.
- `struggle_press` is still sent for the computer, as before.
