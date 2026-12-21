# A big planet "stuck at Getting ready": the link lost before the match (Netcode, 2026-12-20)

Orb's LAN playtest of d0e047ef with Orb 2 (`docs/ep/reviews/orb-lan-playtest-2026-12-20.md`): hosting a big planet hung at "Getting ready…" on both PCs; a small planet worked.

## What happened (both PCs' LAN logs, read locally; nothing from them is copied here, RL-267)

| Time | Orb's PC (host) | The old PC (joiner) |
| :--- | :--- | :--- |
| 00:04:00 | | calls; the host's offer arrives; starts building the big planet |
| 00:04:02 | hears its friend: "Your friend is here. Getting ready…" | |
| 00:04:45 | | built (45 s); the warning page |
| 00:04:52 | | I understand pressed: "Getting ready…" |
| 00:04:52 to 00:05:52 | no hello ever arrives | no answer ever arrives |
| 00:05:52 | cancelled | cancelled |

The small planet, right after: build 17 s, warning, press, and the match began within the same second.

**The cause** (by reading the code; ENet can't run on this PC, a firewall prompt):
1. ENet drops a peer that doesn't service its link for about 5 s by default (`set_timeout` 32, 5000, 30000).
2. A big planet's build ends in blocking work. World's numbers: the match start lays the buildings in one call, 12 s on the main PC and several times that on the old one. Then `main.gd` builds the picture in one frame (`_match_built`). So the joiner's link went unserviced long enough to be dropped, before it had sent its hello.
3. Before a match, a closed link was never reported: only a session reports "gone". So both cards kept saying "getting ready".
4. The joiner's calls again were turned away, because the host still held the dead peer in its one slot. It was a silent loop until someone cancelled.

The link logic itself is fine on a big planet. A two-PC probe in one process with real big-planet builds (scratch) connected 0.3 s after the press.

## The fix

| Part | What |
| :--- | :--- |
| ENet tolerates a long frame | `NetEnetTransport.PEER_TIMEOUT` = 32, 180,000, 300,000 on every peer (three minutes at least, five at most). Leaving mid-match is still caught in 8 s by `NetLan.DROP_MS`, so play is unchanged. `oldTimeouts`: tests only |
| A lost link is a card, never a hang | `NetLan._checkLost`. Once the friend has been heard, a link that closes before the match fails the handshake on that PC ("failed", reason **"lost"**). No hello, no match, no more calls. The title and the LAN log say so once |
| The build's progress on both cards | While the joiner builds the host's match it says how far it has got once a second (`{hs: "building", p}`, 0 to 100, then 100 when built). It shows on the joiner's building card, the host's "friend is here" card, and the host's own waiting card during its own build, in steps of 5. An older peer ignores the packet, so PROTO is unchanged. The LAN log names each state once, not each step |

**Not done (follow-ups):**
- Starting the build from the games list, before the call (World's 2). The discovery answer would have to carry the planet, and RL-338 point 4 limits what it carries.
- The host sending its world cache (World's 4).
- Servicing the link during the match start's one call (World's 3). That needs World or Simulation to break that call into steps. The long limits cover it meanwhile.

## The patches (one commit)

| Patch | Owner | sha1 | Files |
| :--- | :--- | :--- | :--- |
| `big-planet-link.patch` | Netcode | `bcd1375ba6eaad29fdf7aafb70ba41a69ca844ea` | `net/handshake.gd`, `net/lan.gd`, `net/lan_link.gd`, `net/enet_transport.gd`, `net/tools/lan_cards_check.gd`, `net/tools/enet_check.gd`, `net/tools/enet_peer.gd`, `docs/net/lan-v1.md` |
| `grant-rendering-main.patch` | **Rendering (a grant)** | `69f1204b0828351b99324551887c64a8f2b455f9` | `render/core/main.gd`: `lan_build_progress()`, from `SimHost.load_progress` (-1 when nothing builds) |
| `grant-ui-cards.patch` | **UI (a grant); Legal reads the words** | `2e63827dcd3f5ad6a39698c056f30b7a17f94d64` | `ui/core/ui_lan_flow.gd` (the percent on three cards; "lost" may save a report); `ui/data/terms.json`: `lan_building_p` "Building the world… {p}%", `lan_friend_building` "Your friend is building the world… {p}%", `lan_fail_lost` "Couldn't start: the link to your friend's PC was lost. Both of you go back and try again. If it happens again, choose Save a report."; `localization/pseudo/ui/data/terms.json` regenerated (`node tools/l10n/pseudo.mjs --write`). UI's yes asked that `reset()` also clears `progress` and `friend_building`: done (UI's own copy for after its aura card, `docs/ui/pending/aura-step/grant-netcode-cards-after-aura.patch`, carries the same). Legal cleared the three lines (RL-433) |

All three apply on main cb9fa3775, 0 CRLF. A game without `lan_build_progress` shows the words as before (the stand-in games in `lan_check`).

## Runs (scratch copies of main 4666f26ee with all three; one Godot at a time, below normal; records in `docs/net/runs/4666f26e/big-planet-link/`)

| Run | Result |
| :--- | :--- |
| `lan_cards_check` (main's data) | **0 failed**. New rows: **build progress**: the host's own build 0 to 95 on its waiting state; the joiner's 0 to 95, rising, on its building state; on the host's "friend is here" state 0, 20, 40, 60, 80, once a second, and gone at the joiner's 100; then the match on both. **lost**: both links cut at the warning; both cards "failed", reason "lost"; no session on either |
| `lan_cards_check --negative-control` | PASS |
| `lan_cards_check` (Orb's state) | **0 failed**, the same rows |
| `lan_check --ticks=1200` and `--negative-control` | 0 failed; PASS. Its links stay open, so neither the "lost" state nor the progress shows there, and its state sequences are unchanged |
| `transport_check` and `--negative-control` | PASS; 4 of 4 breaks caught |
| `enet_check.gd`, `enet_peer.gd` | parsed (`--check-only`) only. The stall row and its control are CI only |
| UI's `hud_check` (with the UI grant) | 9,242 checks, 0 failed |
| The data job's 48 node steps (on main with all three patches) | 0 failed, once `localization/pseudo/ui/data/terms.json` was regenerated (in UI's grant) |
| The probe (scratch: two real links, real big-planet builds) | big: host built 13.1 s, joiner (warm cache) 2.3 s, both in the match 0.3 s after the press; small: 0.1 s |

**For CI (Tools' `ci.yml`), once landed:**
- `enet_check.gd -- --ticks=600 --profiles=lan --join-stall=20000`: the joiner stops 20 s mid-handshake, and the match must start and agree;
- `enet_check.gd -- --ticks=600 --profiles=lan --join-stall=20000 --stall-control --timeout=60`: the same with ENet's own limits must lose the link.

Both are CI only, never run here.

## Recut 2026-12-20: the friend's percent held 6 s

The EP's call, after Rendering's stepped build: the host's card keeps the friend's "building N%" for 6 s after the last word of it, not 3. A joiner's frame can last a few seconds (a medium planet's load step, until World's stepped-load job), and with 3 s the line could drop its percent for a moment. One number in `net/lan.gd` and a sentence in `docs/net/lan-v1.md`; the patch is now `bcd1375b` (was `7af8c2dc`). Rendering's figure will be one rising share: the load 0 to 0.8, then the build 0.8 to 1.

Re-run on main 47a568934 with the whole chain (records in `docs/net/runs/47a56893/hold-6s/`):
- `lan_cards_check`: 0 failed in main data and in Orb's state; the build-progress rows are unchanged.
- Negative control: PASS.

The patch also applies on main alone. `online-link.patch` carries the same line as context, so it was recut with it (`a645f564`). All 13 parked patches apply in order.
