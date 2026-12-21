# Online play in a browser build: the switch and the page check (Netcode, 2026-12-20)

> **Parked by ADR 0016 (Orb, 2026-12-21): there is no browser version for players.** Online play is native only: WebRTC with the add-on, plus LAN. Nothing below is built further:
> - The park for turning browser online on (Legal's row, `render/core/main.gd`'s link gate, UI's web cards) will not be made.
> - The "Later" list at the end is dropped.
>
> **Removed (2026-12-21):**
> - The switch `NetWebRtc.webOn` and the browser's `RTCPeerConnection` probe are gone from `net/webrtc.gd`.
> - `net/tools/web_online_check.gd` is gone, and Tools' matching cut takes its CI steps out of net-2.
>
> What stays:
> - A web build, which is now only the internal test tool, offers neither Online nor the home network: `NetWebRtc.available()` and `NetLanLink.lan_available()` are false there.
> - `net/tools/lan_cards_check.gd` proves it with a web-build row (the test hook `NetWebRtc.webBuild` makes the check act as a web build). The row also checks that a native build offers the home network. Its control reads a native build as the web build and must fail.
>
> The text below is kept as a record of what was proved. The park that added the check is `docs/net/runs/d5e1a42a/web-online/`.

Steps 1 and 2 of the plan in `docs/net/runs/a098dfbf/web-vs-native/README.md`, on the EP's brief. Before them, the web and native builds were shown to play the same matches bit for bit, in Orb's state and in the friend's. **Nothing a player sees changes: the switch is off in every build.** Legal needs a row before any browser peer connection is shown to a player.

## The switch

`NetWebRtc.webOn`, a static in `net/webrtc.gd`, off. It lives in code and not in the trial list, because Orb's state turns every trial row on. So no build's switches can reach it; only a check sets it.

| Build | `NetWebRtc.available()` | `NetLanLink.lan_available()` |
| :--- | :--- | :--- |
| Native, with the add-on | true, as before | true |
| Native, without it | false, as before | true |
| Browser, switch off (every build) | false | false |
| Browser, switch on (a check only) | true when the page has `RTCPeerConnection` | false |

- **No add-on in the browser.** Godot's `WebRTCPeerConnection` in a web build is the browser's own. `NetWebRtc` already uses only Godot's generic calls (initialize, a negotiated data channel, offer or answer, candidates), so nothing else in it changes.
- **No LAN in the browser.** `lan_available()` is false there: a browser can't open the game's UDP port or hear the home network's broadcast. UI shows only Online there.
- **What turning it on needs:** that's the later park. Three pieces:
  - Legal's row;
  - `render/core/main.gd`'s gate. It makes the network link only when the build isn't web, so a browser build has no link today. That's a Rendering grant;
  - UI's web cards (Online only).

## The page check

`net/tools/web_online_check.gd`, in three steps. No network: the page half never sets a local description on Orb's PC, because that starts gathering and opens the browser's sockets.

1. **`--make=DIR`** writes a page with fixtures. They are descriptions rebuilt from codes exactly as the game rebuilds a pasted code (`NetOnlineCode.read`, then `toSdp`):
   - five offers: IPv4; IPv4 and IPv6; four candidates; IPv6; the mid `data`;
   - two answers: `active` and `passive`.
2. **The browser half:** `tools/machine/capture.mjs eval` loads it in headless Chrome. For each offer, `setRemoteDescription` then `createAnswer`. Then Chrome makes its own offer, a browser host's, with no local description set.
   - With `?local=1` it also sets its own offer and our rebuilt answers on it. That gathers, so it's CI's Linux runner only.
3. **`--read=FILE`** gives the verdict:
   - every rebuilt offer was taken;
   - each Chrome answer reads into a reply code that keeps its mid, its role, its ICE text, its fingerprint and the two public candidates of a trickled set. The mDNS host name and the TCP candidate are left out, as the code is built to do;
   - Chrome's own offer reads into a host code the same way;
   - with `--local`, both rebuilt answers were taken.

The switch's rows are the check with no arguments. Each part has a negative control:
- the switch's default read as on must fail a row;
- an offer with its fingerprint line dropped but still counted as good must be refused by the browser and caught.

## Results (2026-12-20, HeadlessChrome 159, Windows)

- **The switch:** 6 rows ok. Its control was caught.
- **The page:** all five rebuilt offers were taken and answered, each with the role `active` and the mid echoed (`0`, and libdatachannel's `data`).
  - Every Chrome answer, and Chrome's own offer, read into a code with its fields kept. Chrome's offer made a 133-letter host code.
  - Its control: the fingerprint-less offer was refused ("Called with SDP without DTLS fingerprint") and caught.
- **The rebuilt answers (`--local`) are CI's alone.** They're unproven until the first CI run.
- **The session in a browser** (a scratch measurement, not in this park): two loopback peers at 120 ms ping, a two-seat Pile-On, 900 ticks, with the LAN game's lead and saves and the checkpoint hashes on the worker pool.
  - This was a single-threaded web build. It gave the same 30 checkpoint hashes and final hashes as native, with the same rollbacks (333 and 363) and no desync.
  - It took 23 s against 13 s native.

Records: `docs/net/runs/17e5eeb5/web-online/`.

## Later (dropped by ADR 0016)

- A native host against a browser joiner, real WebRTC, in CI. This goes in the webrtc job, Linux runner only.
- The web against native compare as a standing check.
- Performance's frame time with browser rollbacks.
- Legal's row, Rendering's link gate and UI's web cards.
