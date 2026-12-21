# Online play with a friend: Netcode's plan (option B, WebRTC)

Netcode, 2026-12-20. Option B of `docs/net/online-options.md`, on Legal's terms (`docs/legal/online-play-terms.md`, RL-423) and add-on notices (`docs/legal/webrtc-notices.md`, RL-428). A plan: nothing in it is built yet. Made with AI assistance.

## In plain words

Online works like LAN play, with one change at the start. There's no list of nearby games, so the two players swap codes by private message. The host's game shows a code; the friend pastes it and their game shows a reply code; the host pastes that. The two games then connect straight to each other. From there it is the LAN match as it is today: the same warning, the same building, the same match, the same Play again.

Each code is about 100 to 135 letters, so it's copied and pasted, never typed. It holds this computer's internet address and the keys for the encrypted link. It holds no home-network address.

## 1. How it fits the LAN path

Everything after the connection is the LAN code unchanged: NetHandshake (hello, offer, adopt, aura, waves), NetSession, the cards, Play again, the reports. Only the link under it is new.

- **NetWebRtcTransport** (`net/webrtc_transport.gd`, new) is a NetTransport like NetEnetTransport. One WebRTC peer connection carries one data channel, negotiated with id 1, `ordered: false` and `maxRetransmits: 0`: unreliable and unordered, as `net/transport.gd` already says WebRTC plugs in. It uses NetTransport's existing encode and decode, so a hostile packet still can't build an object.
- **NetOnlineCode** (`net/online_code.gd`, new) makes and reads the codes (section 2).
- **NetLan.** The online path replaces discovery and the ENet dial with the code swap. Once the data channel opens, `_open()` takes the WebRTC transport through the same seam a check's in-memory link uses (`openFn`). There is no redial: a link that fails before the match is `no_route`, and one lost after it is `lost`, as today.
- **The add-on** (webrtc-native 1.2.2) is used only through Godot's own `WebRTCPeerConnection`. The browser build has WebRTC already and needs no add-on. Online in the browser is not in this plan, and ADR 0016 (no browser version) drops it.

## 2. The code

A code carries only what the other game needs:

- its version;
- offer or reply;
- the ICE user name and password;
- the DTLS fingerprint, 32 bytes;
- the address and port of each candidate on the public internet (IPv4 7 bytes, IPv6 19): a server-reflexive one, or a host one whose address is public, as a computer's own IPv6 address can be;
- a check value.

A reply also carries 2 bytes of the offer it answers, so a reply made for an older code is caught when pasted, not after a 30-second wait.

- **Letters.** Crockford base32: the digits and A to Z without I, L, O and U. It's case-blind, so chat apps that capitalise or wrap lines don't break it. A paste ignores spaces, dashes and line breaks, and reads O as 0 and I or L as 1. The card shows the code in groups of five; Copy copies it as one line.
- **Length.** Measured (park (a)): 102 letters with one IPv4 address, 131 with IPv4 and IPv6. A reply is 3 letters longer. Never more than 200: if there are more addresses than fit, the last go.
- **Home addresses are left out (Legal B4).**
  - Only candidates with a public address go in; a candidate on the home network never does. A candidate's "related address" field is not carried either, because it holds the home address.
  - The other game rebuilds a whole SDP from a fixed template and these fields. Nothing pasted is ever handed to the add-on as text (Legal B5).
  - The cost: two computers behind the same router connect only if the router loops traffic back to itself, and many don't. At home, LAN is the way to play; the `no_route` card says so.
- **Read like any packet (Legal B5).** A pasted code is read only after these checks pass, and each failure is refused with its own reason:
  - a size limit (at most 200 letters, before decoding);
  - the alphabet;
  - the check value;
  - the version;
  - offer or reply;
  - each field's length;
  - the address kinds.
- **Never logged (Legal B3).**
  - The code travels in the states UI shows. NetLan's state log, its log text and its reports never hold it, and no line names an address.
  - A check greps everything a run writes, Godot's output included, for the code and for any SDP or candidate text.
  - The add-on's own logging is checked by that same grep in CI. If the add-on prints candidates, it's a stop until it's silenced.

## 3. UI's four questions

As built in park (b) (`docs/net/pending/online-link/`), which changed two things against the first answers: the joiner's paste box opens with `find({"online": true})`, and a paste that isn't taken is not a failure.

**(1) The same calls as LAN?** Yes, with these changes:

| Call | Online |
|---|---|
| `online_available() -> bool` | **New**: whether this copy can play online (the add-on is loaded). Show Online only when it says so. |
| `host(cfg)` | `cfg.online = true` takes the online path: the offer code is made while the match builds. |
| `find(cfg)` | `cfg.online = true` readies the joiner's paste box. Nothing is made or sent until a paste. |
| `join(code)` | The pasted host code; false if it isn't taken. |
| `reply(code) -> bool` | **New**, the host's: the friend's pasted reply; false if it isn't taken. |
| `paste_why() -> String` | **New**: why the last paste wasn't taken (below); "" when it was. |
| `accept_warning()`, `cancel()`, `play_again()`, `leave()`, `save_report()`, `local_slot()` | As today. |

`net_state` is as today, plus the states below. UI copies the code with Godot's clipboard and never logs it.

**(2) Code length and letters:** 102 letters with one IPv4 address, 131 with IPv4 and IPv6, never more than 200. Crockford base32 (section 2), shown in groups of five, with a Copy button and a paste box. Never typed.

**(3) Join goes straight to pasting a code?** Yes. Join on the online path is a paste box and nothing else. After the paste the joiner's game shows its reply code to send back, and waits.

**(4) New states, paste refusals and failure reasons.** New states:

| State | Who | Carries | Meaning |
|---|---|---|---|
| `online_making` | both | | Asking Cloudflare's address server for this computer's internet address (1 to 5 s; at most 10). |
| `online_host_code` | host | `code` | Send this code to your friend, then paste their reply. |
| `online_join_reply` | joiner | `code` | Send this reply to your friend; waiting for them (at most 5 minutes). |
| `online_connecting` | both | | Both codes are in; connecting straight to each other (at most 30 s). |

Before a paste the joiner's state is `off`: the paste box is UI's own page. After `online_connecting` come today's states: `host_ready`, `join_building`, `join_warning`, `join_ready`, `starting` and the rest.

A paste that isn't taken leaves the card as it was. `join` or `reply` returns false and `paste_why()` says why, for a line at the paste box:

| `paste_why()` | When | Plain meaning |
|---|---|---|
| `code_bad` | Not a whole code from this game: cut short, a typo, other text. | That isn't a code from this game. Copy it again, whole. |
| `code_kind` | A host pasted a host code, or a joiner pasted a reply. | That's the wrong code: each of you pastes the other's. |
| `version` | A code from another version of the game. | Your friend's copy of the game is a different version. Use the same copy. |
| `code_old` | The host pasted a reply made for an earlier code. | That reply is for an earlier code. Send your friend this code again. |

New failure reasons (the `failed` state's `reason`):

| Reason | When | Plain meaning for the card |
|---|---|---|
| `no_webrtc` | This copy can't make the connection (no add-on, or it refused). | Online play isn't working in this copy of the game. |
| `no_internet` | No internet address within 10 s. | Couldn't find this computer's internet address. Check it's online. |
| `no_route` | No direct connection: refused, or none within 30 s of the host's paste (5 minutes for the joiner). | Couldn't connect straight to your friend's computer: one of your networks blocks it. On the same home network, use LAN instead. |

`version`, `files`, `world`, `slow` and `lost` are as today. The words are UI's and Legal's. Per Legal: "computer", not "PC", since the friend is on a Mac.

## 4. Tools' two-sided capture (friend-copy-plan section 3, row 12, step 3)

What the flash read needs is a rollback redrawing the screen, on the host's side and on the joiner's. That needs no sockets: NetLan already runs a second peer inside the same program over a simulated link (`lan-loop`, NetLoopback's profiles of ping, jitter and loss). The pieces:

- **Netcode** adds `NetLan.capture(gameHost, side, profile) -> NetLan`. It is called right after the capture's match starts, and sets `gameHost.lan`. The far peer builds the same match (same seed, AI flags and setup).
  - Both fighters are driven by NetAiDriver: the game's own AI, sent as presses. The far side's presses arrive late, so the drawn side predicts, misses and rolls back, as in a real match. With the in-sim AI on both slots, nothing would ever roll back.
  - The setup needs `v2` slots, which NetAiDriver requires. `side` 0 draws the host's screen, 1 the joiner's.
  - The checkpoint hash runs on a worker thread (`NetSession._hashLater`, WorkerThreadPool). A web capture may be a build without threads, so Netcode proves the helper on a web build before Tools relies on it, and keeps the hash on the game's thread there if it must.
- **Rendering** (a grant on `render/tools/flash_capture.gd`): two page words, `net` (`host` or `join`) and `ping` (a NetLoopback profile name). With them the scene calls `NetLan.capture` after its match starts. Like any network script, it's loaded by path, so a build without `net/` is unchanged.
- **Tools.** The capture build packs `net/` without `net/tools/`, as the friend's preset will. Each pair is one clip with `net=host` and one with `net=join` at the same ping. I suggest two pings: `p80j` (80 ms, a normal friend across the country) and `p200` (the worst we support, 200 ms with 10% loss). That makes 4 captures per scene.
- **Netcode's proof:** a check that runs the capture's helper headless on both sides, counts the rollbacks that redrew a frame, and shows the two sims agree.

## 5. How it's tested

- **On Orb's PC (no sockets):**
  - the code check: round trips, a fuzz of bad pastes and every refusal reason, the "never logged" grep;
  - the cards with a stand-in WebRTC (the in-memory link behind a fake code swap) in `lan_cards_check`, every new state and reason;
  - `lan_check` and `transport_check` as ever;
  - the capture helper check.
- **In CI only.** A real WebRTC run starts two peer connections in one headless program on the runner. It raises a firewall prompt on Windows, so like `enet_check` it never runs on Orb's PC.
  - It uses host candidates on the runner's own address, through a test-only switch the game can't reach. It contacts no STUN server.
  - It covers the code swap, connecting, a full match and agreement, `no_route` (a reply that is never pasted), and the log grep.
  - It needs the add-on's Linux library in CI (section 6).
- **Between two homes:** Legal C10's one real run before the friend's session. Orb and Orb 2 can't do it on one home network (section 2). It needs a second connection, for example a phone hotspot on one computer.

## 6. Decisions for the EP (and Orb where marked)

1. **The add-on in the repo, or fetched?**
   - I recommend fetched: Tools' build step and CI download the pinned zip, check its 37,011,928 bytes and sha256 `98e9446921740d995bd9ca1be48798dc3c2ceed51e044a25ce18b3cff11f56e5`, and unpack only the libraries a build needs (Windows x86_64 4.1 MB, macOS universal 5.2 MB, Linux x86_64 4.3 MB for CI), with the seven licence files.
   - Committing them puts binaries in a public repo; Legal's terms allow it, with the licence texts beside them.
   - Either way it's Tools' preset, Legal's NOTICES and the EP's call.
2. **Same home network (Orb).** Online at home needs LAN or a second connection. Keeping home addresses out of the code (Legal B4) is the reason.
3. **Networks that block direct connections (Orb, later).** Some phone and carrier networks block any direct link. Only a relay (TURN) gets through them, and Legal's terms need Orb's yes and a new row for one. Until then those players see `no_route`.
4. **Order of the parks.**
   - (a) The code and its check.
   - (b) The transport, NetLan's online path and the cards with the stand-in.
   - (c) The CI run, once the add-on reaches CI.
   - (d) The capture helper, any time; Rendering's and Tools' grants go with it.

## What I checked of the add-on

The EP's download, copied into Netcode's scratch and unpacked in an empty folder. Nothing in it was run.

- Its size and sha256 match the release's.
- The `.gdextension` names the libraries for Windows, macOS, Linux, Android and iOS. It excludes web builds (`exclude_tags = ["web", "no-webrtc"]`) and needs Godot 4.3 or later.
- Seven licence files: webrtc-native, libdatachannel, libjuice, libsrtp, Mbed TLS, plog, usrsctp.
- The copyright lines match Legal's block for webrtc-native, plog, usrsctp and libsrtp. The two MPL files are the bare licence text with no copyright line. Mbed TLS's file states the Apache-2.0-or-GPL choice.
- **For Legal (RL-428, point 4):**
  - godot-cpp is in Legal's list but has no licence file in the zip; its MIT text must come from its source.
  - There is no separate Mbed TLS NOTICE file.
  - Nothing in the zip is outside Legal's list.
