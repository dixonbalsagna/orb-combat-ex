# net-ci-exit-stall: two CI fixes from the chain's first run (9d7431f2a)

Netcode, 2026-12-21. One patch, `net-ci-exit-stall.patch`, of Netcode's own files only: `net/webrtc.gd`, `net/tools/webrtc_check.gd`,
`net/tools/enet_check.gd`, `docs/net/rollback.md`. No CI or other director's line changes. Cut on main 5d048bdfa; 0 CR bytes (counted with
node); `git -c core.autocrlf=false apply` on HEAD's four files gives the gated files byte for byte.

## 1. Online add-on, exit 124 (the two-game run)

The run passed every row and printed `WEBRTC: 0 check(s) failed`, then Godot never quit, and the job's `timeout 420` ended it.

- **Cause.** webrtc-native 1.2.2 unloads with `rtc::Cleanup().wait()`. Its source shows that a peer connection is let go only when its
  Godot object is freed (`close()` keeps it). `NetWebRtc` never let one be freed, for two reasons:
  - Its candidate handler was a lambda that captured the link, so the link held `pc` and `pc` held the link.
  - Its transport cache made a second loop: the link held the transport, and the transport held the link.
- **Consequence.** Every connection the check made was alive at exit, and the exit waited forever.
- **Also a game bug.** A native build that had played online could hang on quit in the same way.
- **The fix (`net/webrtc.gd`).**
  - `close()` drops `pc`, `ch` and the transport.
  - The candidate handler is a method (a method's Callable holds no reference to the link).
  - The transport is cached weakly.
  - A link dropped without `close()` is now freed with its connection too.
  - After `close()`, `transport()` gives null, as `connected()` already gave false. NetLan then says "the online link closed before the
    match began" instead of taking a dead link.
- **New gated row in the check:** every peer connection it made is let go once its link is closed (each one held weakly from its
  `begin`). If anything still kept one, the verdict line would say so before the exit stuck.
- **From the same log.** A reply pasted 60 s late still connected (the `measured` line). The late-paste fix planned in
  `docs/net/runs/d5e1a42a/online-ci/README.md` isn't needed for now.

## 2. Network checks 1 of 6: "FAIL stall control: 0 of 1 stalled joiners lost the link"

- **The bug.** The control counted a meeting when either peer reached its session. With ENet's own limits the link is lost as intended:
  - Godot's ENet takes its first round trip as measured (about a frame on one machine), so its 5 s floor decides, and the host drops the
    stalled joiner after about 6 s.
  - But the host's handshake had already sent hellos (its pings stop at 3 s). They waited in the joiner's socket.
  - The joiner, waking at 20 s, read them and started a session alone. That counted as "met".
- **The fix (`net/tools/enet_check.gd`).**
  - The peers have met only if both reached their session and neither reported an error.
  - The line now prints each peer's end: session or none, and its error. A second failure will say which case it is.
- **No change elsewhere.** The CI line, the stall (20 s) and the main row with the raised limits (which passed) are unchanged.

## Gate (local, no sockets)

The two real runs open ports, so they are CI only (the firewall prompt on Orb's PC). CI is their test. Locally, on a scratch copy of main
5d048bdfa with the patch:

| Run | Result |
|---|---|
| A probe on Godot's stand-in peer connection (no add-on, no socket) | All ok: the old lambda shape keeps the link and its connection alive with nothing else holding them (the mechanism); the new shape frees both with or without `close()`, with or without a transport; `NetOnline.close()` frees its connection and then polls to failed with no transport |
| `webrtc_check.gd --check-only`, `enet_check.gd --check-only` | Parsed, exit 0 |
| `online_code_check` and its negative control | Pass |
| `web_online_check` (the switch's rows) | 0 failed |
| `lan_cards_check` and its negative control (NetLan's online rows, on the stand-in) | 0 failed (54 rows ok, the seven online rows among them); the control PASS |
| `node tools/content-screen.mjs --root <the copy>` | 0 hits |

## What to read in CI after landing

- **Online add-on:** the job ends by itself, with the new row `ok every peer connection is let go once its link is closed (0 of N
  still alive ...)`.
- **Network checks 1 of 6:** `caught  the joiner stalled 20000 ms mid-handshake on lan with ENet's own limits: the link was lost (host:
  ...; join: ...)` and `PASS  stall control: 1 of 1`.
