# aura-hello: each player's aura over the network (NP-02)

Netcode's part of the aura pick in a network match: each PC sends its player's aura (UI's `UiAura`) in the hello, the other PC cleans it on arrival, and Rendering's host hooks read it through `SimHost.peer_aura()` and `SimHost.local_slot()` (the interface Rendering asked for). A look for the screen only: never the sim, never the match key, never a hash.

## Landing order

On main **after** UI's `docs/ui/pending/aura-step/aura-step.patch` (it adds `UiAura` and `UiHud.aura_of`) and **after** `docs/net/pending/big-planet-link/big-planet-link.patch` (same four net files). Both cut and checked on main f75599b43; `git apply --check` again on 5744b2123.

| File | sha1 | Owner | What |
|---|---|---|---|
| `aura-hello.patch` | `515042992037d5e4b143d2543e7c81cfa588f825` | Netcode | `net/handshake.gd`, `net/lan.gd`, `net/lan_link.gd`, `net/tools/lan_cards_check.gd` |
| `grant-rendering-sim-host.patch` | `b0f7855570c9fe7a09302ea3565bf764890180cc` | Rendering (grant) | `render/core/sim_host.gd`: `peer_aura()` and `local_slot()`, after `loading()` |

Both 0 CRLF. It also needs Tools' aura_pick row with Netcode's NOT_SIM line (`docs/ui/pending/aura-step/grant-trial-row.patch`), which UI parked to land with VFX's drawing and this hello.

## What changes

- **NetHandshake.** `aura` (this PC's, sent) and `theirAura` (the other PC's, kept raw). `_hello()` adds `"aura"` only when this PC has one, so a hello from an older copy and a hello to one are unchanged. `take()` stores `theirAura` after the protocol check. It is never compared, never in the match key, the world compare or a digest. Extra keys are ignored by an older peer, so no PROTO bump.
- **NetLan.**
  - `auraFn` (this player's look, cleaned) is sent from `shareMatch()`, so every hello of the link carries it, rematches included.
  - `peerAura()` returns the friend's look run through `auraCleanFn` (UI's `UiAura.clean`) on every read, or `null` when their hello carried none or there is no link. Without a cleaner it returns `{}`, so nothing raw is ever handed on.
  - `localSlot()`: the host the first slot, a joining PC the second; with two fights, its pair's slot (`SLOTS2`).
  - lan.gd names no UI class.
- **NetLanLink.** Sets `auraFn` from the game (`lan_aura()`, a check's stand-in), else from its HUD (`UiHud.aura_of(0)`, which is `{}` with the aura_pick switch off: the fighter's own glow), always through `UiAura.clean`; `auraCleanFn` is `UiAura.clean`.
- **SimHost (grant).** `peer_aura()` returns `lan.peerAura()` or null with no network match; `local_slot()` returns `lan.localSlot()` or 0.
- **lan_cards_check.** A new aura row, three ways: two different looks arrive whole on the other PC; a garbage aura on the wire (a 400-letter pattern, a number for the colour, an extra key) arrives as `{}`; a known pattern with an unknown colour arrives with `colour ""`. Each way the match starts on both PCs, the match keys agree, and neither key holds a look.

## Results

Run on main f75599b43 + UI's aura-step + big-planet-link + this park, one headless Godot at a time, below normal priority. Records in `docs/net/runs/f75599b4/aura-hello/`.

| Run | Data | Result |
|---|---|---|
| `lan_cards_check` | main | 0 failed; aura rows ok all three ways |
| `lan_cards_check --negative-control` | main | PASS (the held-back states are caught) |
| `lan_cards_check` | Orb's state (`tools/orb-state.mjs`) | 0 failed; aura rows ok all three ways |
| `transport_check` | main | PASS, 0 failures |
| `lan_check --ticks=1200` | main | 0 failed (893 s) |
| `ui/tools/hud_check` | main | 9,262 checks, 0 failed |
| CI data job, node steps | main | 48 of 48 ok (run on the waves tree, which holds this park; record in `docs/net/runs/f75599b4/waves-hello/data-job.txt`) |

Seen in the rows: the joiner sees the host's `{"colour":"azure","pattern":"blue_jump_sparks"}`, the host sees the joiner's `{"colour":"","pattern":"black_plasma_waves"}`; the garbage aura arrives as `{}`; the unknown colour as `{"colour":"","pattern":"blue_jump_sparks"}`.

## Not in this park

- Drawing the friend's aura is VFX's and Rendering's (their host hooks call the two SimHost functions).
- The aura is not in the replay or the rollback snapshot: it is a look, chosen before the match, and the sim never reads it.
- Online (WebRTC) carries the same hello, so it needs nothing more for the aura.
