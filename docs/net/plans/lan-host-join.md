# Plan: LAN Host and Join inside the game (Netcode, 2026-12-02; A3 working ahead; paper only)

**What this plans.** Today a LAN match starts from the LAN kit: Windows shortcuts on a private program patched from a scratch copy, with the host PC's address baked in, and an administrator firewall step. It plays one fixed match, and every status is in the window's title.

This page plans the in-game way: UI's "Play with a friend" row (`ui/data/modes.json` "lan", state "coming"; UI's cards in `docs/ui/lan-friend.md` section 4), with Host and Join.

**Rows it moves or serves:**
- A-MODES-04 (LAN in the game a tester gets);
- A-NET-02 (no address in shortcuts, no admin step);
- A-NET-04 (statuses on screen, and a report of its own when a mismatch is found);
- A-MODES-05 (rematch and leave);
- A-MODES-10 (the host's picks reach the match);
- A-NET-03 (the drop notice);
- X-08 (five matches, no mismatch, a pulled cable noticed in time).

**Rows it needs:** A-LEGAL-04 and RL-204 (a ruling before any tester preset packs `net/`), and A-PERF-02 (Linux).

## Steps, in order

| # | Step | Whose | Size | State |
|---|---|---|---|---|
| 1 | **The two PCs compare the worlds they built, before the first tick** (`NetWorld`, PROTO 9). A refusal names nothing on screen, and the LAN log has the part | Netcode | done | **landed 70f38921** |
| 2 | **The host's picks travel** (A3 setup-in-hello, PROTO 10). The host's hello carries its setup: mode (1v1, 2v2), fighters, planet size and a seed drawn for this match. The joiner adopts them and builds its world. The world check moves from the hello to a **ready** message each PC sends once built, and both compare before the first tick. A-MODES-10 | Netcode | M | next |
| 3 | **States on screen** (A-NET-04; parked as lan-states: `NetLan.netState`, `onNetState`, `accept_warning`, `cancel`, `save_report`, the failure reasons; the report saved by itself is in lan-kit-readme). The session raises `net_state` events (the states below), and UI draws their words on the card and the edge line. Nothing stays in the title. A detected mismatch saves a report (`NetLan.save`, reason "desync") and says so | Netcode, then UI | M | after 2 |
| 4 | **Find a game without an address** (A-NET-02; parked as lan-discovery: `NetDiscovery`, `NetDiscoveryUdp`, `discovery_check` in CI). The host answers a broadcast on the local network with a short code and its state. Join lists what answered (UI: picked with the D-pad), with "Type a code" as the last resort. The code is made from the host's address, so it is treated as one: on screen only, never in a file or log (Orb's rule, RL-230) | Netcode, then UI | M | after 2 |
| 5 | **Rematch and leave** (A-MODES-05; parked as lan-rematch: `play_again`, `leave`, hellos of a round, the next match on a derived seed). The match-over card's Play again needs both PCs: a rematch message, then a new match from the host with a new seed, and steps 2's ready and world check again. Back to menu tells the other PC, which says so and returns to its menu | Netcode, then UI | M | after 3 |
| 6 | **The drop notice** (A-NET-03, X-08). After 3 s with nothing from the other PC: "Waiting for your friend" on screen (within X-08's 5 s). At 8 s, or at once when the link closes, the computer plays their side, as today (`NetLan.DROP_MS`). The proposal keeps the 8 s hand-over and adds the early notice | Netcode, then UI | S | after 3 |
| 7 | **Into the package**: `net/` in the tester presets, the Windows firewall prompt on the host, and a Linux build | Tools, Performance, Legal | M | needs Legal's ruling first |

Each step ends with `lan_check` rows and a negative control on the loopback. Socket-level rows (discovery, a real link) go to `enet_check`, which runs in CI only.

## States and their words

These are the words for Legal and UI.
- **The screen** is UI's card or edge line, never the window's title.
- **The log** is the LAN log, game numbers only (Legal's condition on the world line, 2026-12-01).
- **"Friend"** is UI's word (`docs/ui/lan-friend.md`). No address, PC name or folder path appears in any of them.

### Hosting

| State | Screen | Sent | Leaves when |
|---|---|---|---|
| H1 waiting | "Waiting for your friend. Your code: K7QM" (Cancel) | answers discovery: game, version, code, "waiting" | a friend calls (H2), or Cancel |
| H2 getting ready | "Your friend is here. Getting ready…" | ping, hello with the setup (step 2) | both ready and the worlds agree (H3), or a refusal |
| H3 starting | "Starting" | ready, with its world | the first tick |

### Joining

| State | Screen | Sent | Leaves when |
|---|---|---|---|
| J1 looking | "Looking for games on this network…", the list ("K7QM, waiting for a friend"), and "Type a code" | discovery broadcast every second | a game is picked (J2), or Back |
| J2 calling | "Calling K7QM…" | ENet calls, again every 3 s (today's rule) | an answer (J3), or 15 s with none (refusal) |
| J3 getting ready | "Getting ready…", then "Building the world…" once the host's setup is in | ping, hello, ready with its world | the worlds agree, and the first tick |

### During and after the match (both PCs)

| State | Screen | Log |
|---|---|---|
| a stall over 1 s | nothing yet (the game holds the tick, as today) | frame lines |
| silent 3 s | "Waiting for your friend" | the line |
| gone (8 s, or the link closed) | "Your friend left. The computer plays their side." | the line |
| paused by the other | "Paused by your friend" | |
| out of step | "Out of step: the two PCs stopped agreeing, so the match stopped. A report was saved.", the last sentence only if the save succeeded (Legal RL-337) | the tick, and the report's file name without its folder |
| match over | the card: Play again / Back. After pressing: "Waiting for your friend to press Play again" | |
| the other went back | "Your friend went back to the menu." | |

## The failure notices

**Legal's words (RL-337, `docs/legal/lan-words-and-terms.md`) are the ones to build, and they replace this table's draft:** the port line names no cause, "download" is "copy", and the worlds line (RL-343) ends "If it happens again, choose Save a report." once UI's button exists; until then it stops after "Close both games and try again." A host's match this copy can't build (step 2, PROTO 10) uses the "different game files" line.

Each one shows on both PCs where it can, starting "Couldn't connect:" or "Couldn't start:", as today.

| When | Words | Today |
|---|---|---|
| no answer to a call in 15 s | "Couldn't connect: no answer from K7QM. Check both PCs are on the same network, then try again." | "Couldn't connect: " plus the transport's reason |
| this PC can't open its port | "Couldn't host: another program is using the game's network port. Close it, then try again." | "this PC's address has changed, or the port's in use" |
| different versions (PROTO) | "Couldn't start: the two PCs have different versions of the game. Use the same download on both." | "protocol 8, this peer speaks 9" |
| different game files (the match key's data hash) | "Couldn't start: the two PCs have different game files. Use the same download on both." | "the other peer is in another match (key, key)" |
| different worlds | "Couldn't start: the two PCs built different worlds. Close both games and try again." | on main since 70f38921, with "say so in the report channel" (UI's wording); Legal's RL-337 ending replaces it in step 2 |
| a wait past 8 ticks asked | "Couldn't start: the connection between the PCs is too slow for a match." | "the other PC asked for an input wait of N ticks; at most 8" |

The keys, versions and parts that today sit in those messages move to the LAN log, as numbers.

## Messages on the wire

- **Unchanged:** ping and pong, the game packets.
- **hello (PROTO 10):** adds the host's `setup`, which the joiner adopts. The match key is then made from the adopted setup on both sides.
- **ready (new):** sent once each PC has built its world. It carries `world` (`NetWorld.digest`), compared as the hello compares it today. The handshake finishes only when both readies agree.
- **discovery (new, its own port, outside any match):** `who` (broadcast) and `here` (game, version, code, state). It holds no game data.
- **rematch and bye (new, in the session):** Play again pressed, and back to the menu.

The wire stays as it is otherwise. The game packets' checks (CD-10) stay in force.

## Open points

1. **The Windows firewall** (Tools, on two real PCs): only the listening PC (the host, and discovery's answerer) needs an inbound rule, and the joiner calls out. Whether a player's first Host can pass Windows' own prompt without an administrator is to be seen on Orb's two PCs (A-NET-01), not assumed.
2. **Legal:** the words above. Also the code on screen, which is built from the host's address, and nothing more is shown. And A-LEGAL-04 before any tester preset packs `net/`.
3. **UI:** the cards and the edge line, from `net_state` events; the code's look; the list's order.
4. **The friend leaving mid-match** (UI's open question 3 in `lan-friend.md`): this plan keeps today's rule, where the computer takes their side and the match goes on. Orb may want "wait" instead.

## What this page does not change

No code, no data, no protocol today. Step 1 is on main (70f38921). Step 2 is the next park, on the EP's word.
