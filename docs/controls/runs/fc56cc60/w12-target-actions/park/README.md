# Parked: the four target actions (previous, next, partner, call), behind `switches.targetActions`, off. Re-cut 2026-12-18

Controls, on the EP's brief of 2026-12-18 (the part that does not depend on Orb's click pick). **Base: main c8c04b593** (the input, data and net files these patches touch are unchanged since cece40917, the tree the stack was built and gated on). Records: `docs/controls/runs/c8c04b59/target-actions-recut/`. The page: `docs/controls/target-actions.md` (updated for the record).

Four named actions; the D-pad is their first binding in the layout data, and the keyboards have keys. **No code reads a button for them: it reads the action.** With the switch off nothing is bound, nothing in the record changes and no file the sim reads is touched.

## What changed in this re-cut

1. **The input record is one 3-bit command plus a level bit, not four edge bits.** The second word grows from 27 to 31 bits: `targetCmd` in bits 27 to 29 (0 none, 1 previous, 2 next, 3 partner, 4 call, **5 nearest reserved for the clicks**, 6 and 7 spare) and `targetManual` in bit 30 (auto-targeting is off; reserved, written by nothing yet, read by nothing). The first cut used bits 27 to 30 for four edges and could not hold two click actions; this one can. If two actions fire on one tick the first of previous, next, partner, call is the command (the hub still reports both edges). The command is written only with the right stick on, as before.
2. The two Job B patches are cut on today's main: the chosen-tap patch (one hunk had moved, re-inserted by hand), and the **tap-strength park is already on main**, so the chosen-tap patch needs nothing before it.
3. The record patch is split out as `target-record.patch` (my files only: `intent.gd`, `layout.gd`, `dodge_held_test.gd`). Simulation's and Netcode's lines stay as two small patches.
4. A check I broke and fixed on the way: my first `_bits` rewrite had dropped five functions from `target_actions_test` (it did not compile); restored, 377 checks pass.

## The parts (apply in this order; `git -c core.autocrlf=false apply --whitespace=nowarn`; 0 CR in every patch)

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `w12-target-actions.patch` | Controls | `sim/input/layout.gd`, `hub.gd` (`target_actions_of`, `target_mod_used_of`), `input_data.gd` (the switch), `swap.gd`; `data/input/actions.json`, `layouts.json` (`targetBindings`), `timing.json` (`switches.targetActions` false; `target.keepStickTicks` 6); `sim/input/test/target_actions_test.gd` (+ `.uid`); `docs/controls/target-actions.md` | d8aa3a0fb314b80e3fdb352b85ce036b775f7247 |
| `grant-tools-schema.patch` | **Tools (a grant)** | `tools/schemas/input-layouts.schema.json` (`targetBindings`) and `input-timing.schema.json` (`switches.targetActions`, `target.keepStickTicks`). Only optional properties are added, so the fixtures under `tools/fixtures/virtual/data/input/` need no change (data job self-test passes) | 680c6c7980162b6cdaed6153666a86d4e3fe561d |
| `w12-target-tap-chosen.patch` | Controls | the tap for a change the player chose: `haptics.gd` (text `step`; limits 8 ticks gap, 4 in 60), the refusal row `no_target`, `timing.json` (`haptics.targetTap.chosen`), `target_tap_test.gd`, `target-tap.md` | d822e0e2dcc24c3efc1969866838b0a85dc8eaa3 |
| `grant-tools-schema-tap-chosen.patch` | **Tools (a grant)** | `input-timing.schema.json`: `haptics.targetTap.chosen` | 34e3e10f9528b90d7f89c24405b6123f158ce455 |
| `target-record.patch` | Controls | the record: `intent.gd` (`BITS2` 31; `TARGET_NONE`..`TARGET_NEAREST`; `targetCmd`, `targetManual`; clear, apply, pack, unpack), `layout.gd` (writes `targetCmd` under `right_stick_on()`), `dodge_held_test.gd` (width 31). **Apply with the two lines below, not alone** | a5739e33870bb3f8052c44283823bdd8842ec591 |
| `needs-simulation.patch` | **Simulation (exact line, a comment)** | `sim/core/replay.gd` header comment: "27 bits" to "31 bits". Nothing else in sim/core: `SimHash`, the replay's read and the net digest go through `pack2` and `unpack2` | 9a01b6595aa4679b78e751eb7e22096dba3c4aea |
| `needs-netcode.patch` | **Netcode (exact lines)** | `net/tools/word_check.gd`: the wire's top byte `0x08` to `0x80` (bit 31), the two "past 31 bits" messages, and the "every field set" row (`targetCmd = 7`, `targetManual = true`, `| (7 << 27) | (1 << 30)`) | aa0c2a3fc79f09df664d87c15301abc2a0df1739 |

The record patch widens the second word, so **a build without it refuses a packet or a replay whose word has a new bit set**: land it with the two small ones together, on both PCs, after the co-op test, as before. With the switch off nothing writes the bits, so the record is the same integer as main's (the hashes below).

## Gates (all on a copy of main with all seven patches applied; Godot below normal priority, at most 2 at once)

| Gate | Result |
| :--- | :--- |
| Data job (all 37 steps; `validate.js --self-test`, `validate.js`, the determinism lint, the record-paths and the rest) | 35 of 37 rc 0; the other two (`check-scripts-table.mjs --check`, `lint-horde-default.mjs`) need a git folder, which the copy has not: **rc 0 on main** (368 scripts, 0 unreviewed; 32 of 368 miss, all in the baseline). `validate.js`: 356 files, 0 errors; self-test 8,640 data cases; the new test is under the `sim/input/test/*_test.gd` glob and starts no match |
| Controls checks: every `sim/input/test/*_test.gd` | 52 of 52 pass, 0 SCRIPT ERROR. `target_actions_test` 377 checks, `target_tap_test` 151, `dodge_held_test` 49, `hub_test` 62, `layout_test` 131, `remap_test` 147, `b_no_beam_layouts_test` 8 |
| `word_check` (Netcode's, with the netcode lines) | 646 checks, 0 failed |
| `transport_check` | pass, 0 failures |
| `rollback_check --seeds=1 --ticks=1200 --delay=auto` | PASS, 9 sessions, 21,600 confirmed-tick hash comparisons, 0 failures (a first run hit its 1800 s limit under load; re-run at 3600 s) |
| `rollback_check --ticks=240 --negative-control` | PASS, 14 breaks caught, 0 missed |
| `desync_check --seeds=1 --ticks=600 --profiles=lan,p120` | PASS, 18 runs, 18 checkpoints matched |
| `desync_check` negative control | PASS, 10 breaks caught, 0 missed |
| `replay_xproc_check` | PASS, 6 replays from 2 recording processes: Hard 0ab1a7d5f766bc8e, Easy 030aadec406b8a81, Medium 94504f7cc412c89e (not compared to a main run here; the golden below is) |
| `replay_xproc_check` negative control | PASS, 4 of 4 breaks caught |
| `golden.gd` regenerated, compared to main's | **same as main** (switch off: the sim is untouched) |
| `parity.gd` | golden check passed |

Rows in `target_actions_test` that would fail (not broken on purpose here) if the layout writes a command with the right stick off, if two actions on one tick give anything but the first, if a value 0 to 7 corrupts the dodge bit beside it, or if bit 31 is accepted.

## NEEDS FROM EP

- **Simulation (a comment line):** `sim/core/replay.gd` header, "27 bits" to "31 bits" (`needs-simulation.patch`). Nothing else of theirs changes.
- **Netcode (test lines):** `net/tools/word_check.gd` (`needs-netcode.patch`). Later, with the clicks only: `NetSession.predictWord` keeps just the held bits; the level bit 30 must join its keep mask then (a held setting must be predicted, an edge is not). Not needed now: nothing writes bit 30 yet.
- **Tools:** the two schema grants. The data job rejects `layouts.json` and `timing.json` without them (both schemas are closed). A `layout-target` cross-check in `tools/lib/xref-input.js` is still not written.
- **UI:** labels for the four action ids in Remap; the hints toggle on Back waits for Back to come up with `SimInputHub.target_mod_used_of(slot)` false; hint words "Next target" and "Previous target" (Legal reads them); the refusal word "No one else" for `no_target`.
- **Encounter:** the step cue (`horde_target` text `step`) and `press_refused` source `no_target`; previous is the screen's left. **Animation, Audio:** the turn and the sound for every chosen switch.
- **Landing order:** these seven, the switch stays off. The clicks come later behind `switches.targetClicks`, after Orb's pick.

## RISKS

- The Back-and-direction chord for a pad that strikes on the D-pad is the one part nobody has held (Back is also the hints button). Its four chords are a line each in `data/input/layouts.json`.
- With the right stick off, the command would not ride the second word (it is the right stick's): the hub still reports the edges, the sim would not see them. Orb's builds have the right stick on.
- Keys are a first pick (U, O, H, M solo; J, L, K, I swapped; 1, C, Tab, 2 shared left; 8, 9, 0, 7 shared right).
- Command 5 and bit 30 are reserved; nothing reads them. Keep them unused until the click build, or an old replay could meet a new meaning.

## NEXT

Frozen until the EP confirms the commit. The clicks wait for Orb's pick.
