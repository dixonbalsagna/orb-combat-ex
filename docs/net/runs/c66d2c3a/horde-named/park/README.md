# Netcode's checks name the match they test (Netcode, 2026-12-17)

**What this park is:** the network checks only. Nothing in the game changes.

**The trap:** in Orb's state `data/fight/horde.json` is on. A setup that names no `"horde"` is then a Pile-On (`sim/core/sim.gd` reads the data's switch). Tools' lint (`docs/tools/horde-default-lint.md`) listed 8 of Netcode's checks, and `rollback_check --setup=trial` failed in Orb's state.

## What failed, before

On a scratch copy of main c66d2c3ab in Orb's state (`orb-state.mjs`: 29 keys of 26 rows, 0 wrong):

- `rollback_check --setup=trial` stopped at once (exit 1) with "the trial setup doesn't know trial switch(es) kept_target (Pile-On only, and these matches now play Pile-On), roof_send …". `NetTrial.apply` refused every Pile-On only switch, because the one-on-one trial's `SETUP` names no `"horde"`, and the data's switch is on.
- `rollback_check` and `desync_check` on the default setup passed, but as a Pile-On: the one-on-one they were written for wasn't being tested in Orb's state (`rollback_check`: 3 sessions, 1,800 hash comparisons; `desync_check`: 18 runs). The other one-on-one setups of the 8 checks did the same. None of the 8 is run by a CI job of Orb's state today, so nothing went red.

## The fix

Each check names `"horde"` where it picks its setup, for what it tests. All of these test the one-on-one, so they say `"horde": false`. The Pile-On has its own setups, which already said `"horde": true` (`NetTrial.pileOnSetup`, `rollback_check --setup=pileon`, `lan_check`'s Pile-On rows). The two-fight setups (`NetLan.SETUP2`, `SETUP2X`) already said false.

| File | What changes |
| :--- | :--- |
| `rollback_check.gd`, `desync_check.gd`, `spectator_check.gd` | Where the setup is picked by name: a setup that names no `"horde"` gets `"horde": false`. That covers every one-on-one setup in their tables, `trial` included. `desync_check`'s `--ai-timers` setup names it too |
| `net_straight.gd`, `enet_check.gd`, `enet_peer.gd` | `NetStraight.setupNamed(name)`: the same rule, for the straight runs and both ENet peers, so all three processes play the same match. `enet_check`'s first line says the mode |
| `swing_check.gd`, `two_pc_check.gd` | Their `SETUP` names `"horde": false` |
| `transport_check.gd`, `word_check.gd` | `MATCH` (`{"horde": false}`) replaces the `{}` of every match they play, its key and its saved setup |
| `delay_check.gd` | Starts no match: it only reads `NetLoopback.PROFILES` as a table of links. The lint's opt-out comment says so |
| `trial.gd` | `NetTrial.apply(on)` no longer refuses the Pile-On only switches for the one-on-one trial: its matches are named duels now, so those switches never act in them. `SETUP` itself still names no `"horde"`, because Simulation's `fall_flight_check` and `horde_body_check` merge it into their own Pile-On setups. With `"horde": false` in it, their matches would have become duels |

**Tools' file** (`grant-tools-horde-default.patch`): `node tools/lint-horde-default.mjs --write` takes the 8 out of `tools/horde-default.json` (73 to 65). It must land with or after the net patch, because the lint fails a removed script that still misses.

| Patch | sha1 | Files |
| :--- | :--- | :--- |
| `net-horde-named.patch` | `6f0e838a72de2f188b4cdbf6b08f0d779ef7d268` | the 12 files above, `net/tools/` only |
| `grant-tools-horde-default.patch` | `6dc1092547c7ea43e280c94e250554b501f335a0` | `tools/horde-default.json` |

Both `git apply --check` clean on main 25a792e72, 0 CRLF. With both: `lint-horde-default.mjs` "65 of 366 scripts miss, all in the baseline (65)"; `trial-switches.mjs --check` "23 row(s) fit this tree and Netcode's trial setup knows each".

## Runs

Scratch copies of main c66d2c3ab, one Godot at a time, below normal priority, headless, each through `tools/godot-run.sh --fresh`. The command lines are CI's. Records: `docs/net/runs/c66d2c3a/horde-named/`.

**Before** (Orb's state, main as committed): `rollback_check --setup=trial` exit 1, as above. `rollback_check` and `desync_check` on the default setup exit 0, playing a Pile-On.

**After, in Orb's state: every one of CI's command lines for the changed checks, 45 runs, all exit 0, 0 FAIL lines, 0 script errors.**
- `rollback_check`, 22 runs: `--setup=trial` (PASS, 2 sessions, 120 hash comparisons; 3 streams, 2 grabs and 3 ballistic shots in the straight runs, so the trial switches were exercised) and its negative control (4 breaks caught, 0 missed). Then default, `field`, `--ai`, `--takeover=150`, `--drop=150`, `--ai=sim`, `depth`, `planet2` and `kick`, each with its negative control, plus `calm` and `--right-stick`. The two-fight lines (`fights2`) were not rerun: their setups already said "horde": false, so this patch doesn't change them.
- `desync_check`, 11 runs: `--setup=trial --seeds=auto` on lan (5 runs, 11 checkpoints matched; it picks seed 29) and on p120, with lan's negative control (2 breaks caught); default, `--ai-timers`, `kick` and `field`, each with its negative control.
- `spectator_check` (negative control: 5 breaks caught), `delay_check`, `transport_check` (4 of 4 breaks caught), `swing_check --right-stick` (315 checks, 0 failed), `word_check` (646 checks, 0 failed) and `two_pc_check --self-test` (0 failed), each with its negative control.

**After, on main's data: 10 runs, all exit 0.**
- One of each changed check: `rollback_check --setup=trial` and default, `desync_check` default and `--setup=trial` (the same seed 29, 11 checkpoints), `spectator_check`, `transport_check`, `swing_check --right-stick`, `word_check`, `two_pc_check --self-test` and `delay_check`.
- `enet_check.gd` parsed with `--check-only`: no errors.

Each Godot run prints its usual exit-time leak lines (ObjectDB, resources still in use) with exit 0.

## Not run
- `enet_check`, `discovery_check` and `addr_check`: CI only (a firewall prompt on Orb's PC). `enet_check.gd` was parsed (`--check-only`), not run.
- `lan_check` and `lan_cards_check`: unchanged; they already name their modes.
