# Online play: the options (Netcode, 2026-12-20)

For the next pre-alpha (Orb's list, item 1): Orb's friend joins from another house, and LAN stays. Orb asked: "Would it be prudent to have a separate dedicated server application to run?"

## The short answer

- **No dedicated server for two-player co-op.** Our match is deterministic and rolls back. Each PC runs the whole game and only the two players' presses cross the wire, so there is nothing for a server to compute. A server in the middle only adds a hop to every press.
- **What a server could add is narrow.** It could carry the packets when the two PCs can't reach each other, or hide each player's address from the other. A relay does both, and it is not a game server.
- **Recommended:** peer to peer over WebRTC, which our transport design already plans (`docs/net/rollback.md` section 11), with LAN as it is today. Steam's networking comes later, when the game is on Steam.

## What blocks any of these today

- **Legal.** RL-338 (`docs/legal/lan-words-and-terms.md`, section 2, point 5) allows no internet play, relay, port forwarding or automatic router opening. RL-204 and RL-339 say a build with network code for anyone beyond Orb and Orb 2 goes to Legal first, with new privacy words. A friend in another house is that.
- **Orb's call (ADR 0005, zero budget).** Any new account, outside service or spend.

## The options

| | A. Host opens a port (ENet, as today) | **B. Peer to peer, WebRTC** (recommended) | C. Dedicated server or relay | D. Steam (later) |
| :--- | :--- | :--- | :--- | :--- |
| **What the players do** | The host forwards a port on their router (or the game asks the router by UPnP), then reads a code that holds their public address. The friend types it | The host shows a code and the friend types it (with a small lobby service), or the two paste one long code each way through their own chat (no service) | Both pick "Online" and type a short code; both connect to the server | Invite a Steam friend from the Steam overlay; no code |
| **Latency for our rollback** | The direct path between the houses: about 15 to 50 ms round trip in one country (estimate). Our input delay picks 2 to 3 ticks, and the checks prove agreement to 120 and 200 ms | The same direct path. If the pair can't connect directly, a relay adds its detour (estimate 5 to 40 ms) | Every press goes via the server: the two paths to it, never shorter than direct | Valve's relays: about direct, often better |
| **What runs where** | Only the two games. The host's router must allow it, and carrier-grade NAT (some ISPs) makes it impossible | Both games, with the `webrtc-native` extension (new dependency). A public STUN server (free) tells each PC its outside address. A tiny signalling or lobby service, if wanted. A TURN relay only for pairs whose NATs refuse | A server running all the time (a small virtual machine, or Godot headless), and the two games | The Steam client on both PCs; Valve runs the relays |
| **Cost** | None | None for STUN (public) and copy-paste codes. A lobby service fits a free tier but needs an account (Orb's call). TURN costs by traffic, with small free tiers on an account (Orb's call) | A server costs monthly (Orb's call), or a free tier with limits, and someone runs it | Steam Direct's fee per app (Orb's call). Needs the store page, so the title clash must be settled first |
| **Security and privacy (Legal reads)** | The host's address is in the code. An open port on the host's PC can be reached by anyone on the internet, so packet checks need hardening. Unencrypted. RL-338 point 5 forbids it today | Each player's public address reaches the other, and STUN's operator sees it. A lobby service sees both addresses and the codes (keep no log). Encrypted by WebRTC (DTLS). Nothing is opened on the router | Players' addresses go only to the server, and its operator holds them (we would be responsible: a privacy note, no logs). Encrypted only if we build it | Addresses stay hidden behind Valve. Encrypted. Valve's terms apply |
| **Work** | Small (the transport is built): UPnP, a code from the public address, hardening. Router success varies | Medium: the extension, `NetWebRtcTransport` (designed), the code cards (UI, Legal words), then a lobby service if Orb agrees | Medium for a relay, more for anything that runs the game; plus running it | Medium: GodotSteam, lobbies, Valve's sockets; only once the game is on Steam |

## Recommendation

1. **Build B for the pre-alpha.**
   - Start with copy-paste codes and the free public STUN. That needs no account and no spend.
   - If Orb wants short codes, a tiny lobby service on a free tier is a one-step add (Orb's call: an account).
   - Test Orb's two houses first. If they can't connect directly, a TURN relay is the fallback, and it's Orb's call.
2. **Keep LAN exactly as it is.** Same cards, same checks. Online is a second way to Join or Host.
3. **Skip A.** Legal's current terms forbid it, it opens a port to the internet on the host's PC, and it fails behind carrier-grade NAT.
4. **No dedicated server.** For two-player co-op it buys only what a relay buys, at a monthly cost and with a machine to look after. Revisit only for many-player modes or public matchmaking.
5. **Steam later.** It's the best experience: invites, no codes, hidden addresses, free relays. It waits on the store page.

## What the checks already cover, and what's new

- **Covered:** the rollback, desync, spectator and transport checks run on any transport. The interface is the same, and `impair()` wraps a WebRTC channel as it wraps ENet. Rollback is proved to agree at 120 and 200 ms round trips.
- **New, once B is built:** a two-process WebRTC check like `enet_check`. It would raise a firewall prompt like ENet's, so it runs in CI only. A Legal row for the code and the outside services. UI's Online cards.
