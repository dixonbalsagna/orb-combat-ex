# online-link: the online link and NetLan's online path (park (b) of the online plan)

Part (b) of `docs/net/plans/online-webrtc.md`. It adds the code swap, the WebRTC link and NetLan's online path, with UI's calls. On this PC every row runs with the WebRTC side a stand-in: no socket, no address server, no add-on. The real add-on is exercised first in CI, in part (c).

| File | sha1 | Owner | What |
|---|---|---|---|
| `online-link.patch` | `a645f564930d0e607d0229b3fbaca99410c360d9` | Netcode | new `net/online.gd` (NetOnline), `net/webrtc.gd` (NetWebRtc), `net/webrtc_transport.gd` (NetWebRtcTransport); `net/lan.gd`, `net/lan_link.gd`, `net/tools/lan_cards_check.gd` |

**Landing order:** after UI's `aura-step` (and its `grant-netcode-cards-after-aura`), `big-planet-link`, `aura-hello`, `waves-hello` and `online-code` (landed in NP-1). It edits the same net files and was cut on all of them, on main 4c8552055; the chain and this park also apply on f87c38216. 0 CRLF. No grant: nothing outside `net/` changes.

## What it does

- **NetOnline**, the code swap.
  - The host makes its offer code as soon as Host is pressed online, while its match builds.
  - The joiner makes nothing until the host's code is pasted (Legal B1), then makes its reply.
  - The host reads the reply, and the two games connect.
  - Every code made or read goes through NetOnlineCode (park (a)).
  - Waits: 10 s at most for the internet address; 30 s for the connection after the host's paste; 5 minutes for the joiner's reply to be pasted and connected.
- **NetWebRtc**, the WebRTC side, through Godot's own WebRTCPeerConnection.
  - One negotiated, unordered data channel that never resends.
  - Cloudflare's address server only (Legal B2).
  - It prints nothing.
  - `available()` is true only when the add-on's class (`WebRTCLibPeerConnection`, the one Tools' load check reads) is registered, and never on the web. Without the add-on, Godot's own peer connection is a stand-in whose calls only warn, and its `initialize()` even says OK, so it's never asked.
- **NetWebRtcTransport**, the game link over the channel: the same bytes as every transport. A packet longer than 64 KB, or one that decode refuses, ends the link (Legal B5). NetLan then says `lost` before the match, or `gone` in it.
- **NetLan.**
  - `hostOnline`, `findOnline`, `joinOnline`, `replyOnline`, `pasteWhy`.
  - The swap runs in the menus' frame until its link is open. The link then becomes the game link through the same seam a check's in-memory link uses.
  - A game that ticks before the link is open waits; it doesn't fail.
  - New states: `online_making`, `online_host_code`, `online_join_reply`, `online_connecting`.
  - New failure reasons: `no_webrtc`, `no_internet`, `no_route`.
  - **The code is never kept:** it's in the state UI's card gets, but the state log drops it, and the LAN log names states only.
- **NetLanLink, UI's calls:**
  - `online_available()`;
  - `host({"online": true})`;
  - `find({"online": true})`, which readies the paste box;
  - `join(code)`, the host's code;
  - `reply(code)`, the friend's reply;
  - `paste_why()`: `code_bad`, `code_kind`, `version` or `code_old`.

  The plan's section 3 now says this, including two changes from the first answers: the paste box opens with `find`, and a paste that isn't taken is not a failure. `rtcFn` lets a check give the stand-in.

## Results

Run on main 4c8552055 with the chain and this park, headless, one Godot at a time, below normal priority. Records in `docs/net/runs/4c855205/online-link/`.

| Run | Data | Result |
|---|---|---|
| `lan_cards_check` | main | 0 failed; all seven online rows ok |
| `lan_cards_check --negative-control` | main | PASS; with home candidates carried into the codes, 3 online rows failed |
| `lan_cards_check` | Orb's state (`tools/orb-state.mjs`) | 0 failed; all seven online rows ok |
| `transport_check` | main | PASS, 0 failures |
| `lan_check --ticks=1200` | main | 0 failed (703 s) |
| `ui/tools/hud_check` | main | 9,263 checks, 0 failed |
| CI data job, node steps | main | 48 of 48 ok |

The online rows of `lan_cards_check` use a stand-in WebRTC side (`FakeRtc`). Its descriptions are like the add-on's: a home stand-in host candidate, plus a documentation internet address or none. It connects over the row's in-memory link once each side holds the other's description. The rows:
- **The whole way:**
  - each code carries only its internet address;
  - nothing is made on the joiner before its paste;
  - junk is `code_bad`, the host's own code `code_kind`, a reply for an earlier code `code_old`;
  - a paste with spaces, a line break and lower case is taken;
  - the warning is held until its press, then the match on both over the online link, and they agree;
  - states in order on both computers;
  - no code in either state log, and no code, address or description in the LAN log.
- `no_internet`: only a home address, so no code is made.
- `no_webrtc`: no WebRTC side, on Host and at the joiner's paste.
- `no_route`, twice: a refused connection fails both cards; one that never comes is waited out (30 s) on the host's.
- Without the add-on this build doesn't offer Online.
- **Negative control:** with home candidates carried into the codes (`NetOnlineCode.testBreak = "host"`), the online rows must fail, and they do, alongside the check's existing breaks.

## Risks, for part (c)

- **How long the joiner's connection waits.** The joiner's WebRTC starts its connection checks as soon as it has the host's offer, but the host's side answers only after its player pastes the reply. If the add-on's connection checks give up after about 30 seconds of no answer (libjuice's usual limit), a host who takes longer than that to paste makes both sides `no_route`. Part (c)'s CI run will measure it by pasting the reply after 10, 30 and 60 seconds. If it's short, the reply card tells the joiner to send it at once, or the swap changes.
- Codes, descriptions and addresses in the add-on's own output: part (c)'s log-grep row, which fails the job (the EP's decision).

**Recut 2026-12-20:** one context line follows big-planet-link's 6 s hold (`6.0 * NetHandshake.BUILD_EVERY_MS`). Nothing else changed; the patch was `a626c23d`.
