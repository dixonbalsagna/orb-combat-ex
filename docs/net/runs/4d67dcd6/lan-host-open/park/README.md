# lan-host-open (Netcode, 2026-12-10)

Orb's LAN co-op test of fdc0ed4d failed: every join showed "failed no_answer" after 15 s, and the hosting PC had nothing bound on UDP 47100. The EP's reading was right, and there was a second failure behind it.

`lan-host-open.patch` (built on main 4d67dcd63; applies there with `git apply --check`; 0 CRLF) changes only Netcode's files:
- `net/lan.gd`
- `net/tools/lan_cards_check.gd`
- `docs/net/lan-v1.md`

No grant is needed: `render/core/sim_host.gd` and `main.gd` are untouched.

## The cause

**1. The host's port never opened.**
- UI's start menu holds the sim. It says it's open the way How to play does, and `main.gd`'s `_hold_for_overlay` sets `SimHost.paused`.
- The network cards live in that menu, so a hosting PC waits paused.
- Its link opened only inside `NetLan.tick()`. A paused `SimHost` calls `idle()` instead, and `idle()` returned at once while there was no link. So nothing ever listened on 47100.
- Seen in the real game scene: `render/main.tscn` run normally (not in manual mode), with Host started from its own menu and the port swapped for an in-memory link.
  - On main, the host's match is built and handed to the link and the sim is paused, but the link never opens. The joiner calls and fails.
  - With the patch, the link opens there and the joiner is answered.

**2. Behind it, neither PC would have started.**
- Once the link is open, a held PC's `idle()` told the other PC "paused" every frame.
- Both PCs are held at their cards:
  - the host at the waiting card;
  - the joiner at the warning page;
  - for Play again, both at the match-over card, which is the pause menu.
- After the handshake, each PC's state would be "paused by your friend" instead of "starting". The cards close only on "starting".
- `lan_cards_check`'s control shows it: with fdc0ed4d's pause-before-the-match put back, the held join row fails.

## The fix (`net/lan.gd`)

- **The host opens its link from the menu frame.** `_listen()` runs from `poll()`, which NetLanLink calls every frame, held or not. A UI host opens its link once its match is built and the game's ticks go through the link. Opening runs no tick.
  - A host whose game ticks has opened it on its first tick already, as before.
  - A port that won't open is "port" on the host's card, as before.
- **A held PC says nothing about a pause before its match begins.** "Begins" means this PC's session has run a tick (`begun()`). Until then, `idle()` keeps the link and the hello going with `net.frame(now, 0)`: no tick runs and no pause is sent. The pause save is skipped too, since a match with no tick has nothing to keep. From the first tick on, a pause is a pause, exactly as before.
- **A pause heard before the match began doesn't count.** `netState` ignores it, and `setUp` clears it as the session starts. `setUp` is the `configure` callback NetHost calls from `_start`, for a first match and for a rematch alike.
- **Two test switches** for the controls: `NetLan.listenEarly` and `NetLan.quietBefore`.

**Not changed:**
- NetHost, NetHandshake (PROTO 10; the version and files handshakes), NetSession and NetSnapshot.
- The kit's path (`--lan-host`): it has no discovery, so it opens on its first tick as before.
- The sim and the data. Nothing in `sim/` loads NetLan (it appears there only in two comments), so the golden can't move.

## The joiner and a rematch

- **The joiner's port: no.** `pump()` opens the joiner's link from the menu frame before its match is built, held or not.
- **The joiner's start: yes, without the fix.** It had the second half: held at its warning page after the press, it would have shown "paused by your friend" and never started. The same rule fixes it.
- **A rematch's port: no.** The link stays open, and the rematch's handshake runs on the same connection.
- **A rematch's start: yes, without the fix.** The match-over card is the pause menu, so both PCs are held through the rematch's handshake. The same rule fixes it, and the held Play again row checks it.

## Checks

The checks ran on scratch archives of main 4d67dcd63.
- Each run went through `tools/godot-run.sh --fresh`, headless and below normal, with at most 3 Godot processes at once.
- Only in-memory links were used: no socket and no port.
- The run records are in `docs/net/runs/4d67dcd6/lan-host-open/` (`lanes.txt` lists every command).

**The real game scene** (scratch probe `zz_host_real.gd`, kept in the run records):
- What it does:
  - It runs `render/main.tscn` normally with the network link on.
  - It closes the first run's How to play, then opens the start menu, which holds the sim.
  - It starts Host from that menu with `UiHud._lan_start`.
  - A second NetLanLink in the same process joins it, held until its own "starting".
- **On main:** the host's match is built and handed over, and the sim stays paused, but the link never opens. The joiner goes join_calling, then failed. That is tonight's failure.
- **With the patch:**
  - The link opens with the sim paused and 0 ticks run.
  - The host goes host_waiting, host_ready, starting; the joiner goes through the warning to starting.
  - The host ran 0 ticks before its "starting". Then both ran 301 ticks, matched 4 checkpoints each, and had no desync. Neither ever showed "paused by your friend".

**CI's LAN rows, with the patch** (all exit 0):

| Command | Result |
|---|---|
| `lan_cards_check` | 0 failed. Every existing row passes, and so do the three new held rows (held host, held join, held Play again) |
| `lan_cards_check --negative-control` | PASS. The states-off rows failed as before. With `listenEarly` off (main's host), the held host and held join rows failed: the joiner got "failed". With `quietBefore` off (main's pause before the match), the held join row failed: both PCs sat on paused_by_friend with 0 ticks and their cards never closed. The held Play again row failed the same way |
| `lan_check --ticks=1200` | 0 failed. The in-match 60 s pause row still says "Paused by the other player" |
| `lan_check --ticks=1200 --negative-control` | 0 failed |
| `two_pc_check --self-test --ticks=900` | 0 failed |
| `two_pc_check --negative-control --ticks=900` | 0 failed |

**Not run here:** `enet_check`, `discovery_check` and `addr_check`. They run only in CI, because a socket on this PC could raise a firewall prompt.

**The golden** can't move: no sim or data file is touched.

## Risks

- **A pause pressed before a match's first tick isn't sent.** In practice this can't happen: "starting" closes the cards, and the first tick runs in that same frame.
- **Not tried here: the real socket.** The ENet transport is unchanged, and `enet_check` and `discovery_check` stay CI-only. Orb's next build is the first time the opened port meets the two real PCs. The EP has already ruled out the firewall.
