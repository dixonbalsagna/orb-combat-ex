# Web against native: do a browser build and a desktop build play the same match? (Netcode, 2026-12-20)

The EP's brief: before a browser copy can ever join a desktop host online, the two must step the same matches bit for bit. Compare them with no network, in Orb's state and in the friend's.

## The answer

**Yes, for everything measured.** On main a098dfbf0, the web build (WebAssembly, single-threaded, headless Chrome through Tools' launcher) and the native build (Godot 4.7.2 on Windows x64, headless) give the same report line for line, in both states.

| Compare | Result |
| :--- | :--- |
| Orb's state: native against web | **THE SAME**, all 121 lines (A 60, B 30, C 30, end) |
| The friend's state: native against web | **THE SAME**, all 121 lines |
| Negative control: the friend's web build with one ulp added to a fighter's hit points at tick 500 of match A | **DIFFERENT**, first at match A tick 540 (digest, state hash), the next checkpoint |
| Sanity: this harness against `two_pc_check` itself, native, its matches A and B | **THE SAME**, all 90 lines |

Each line is a checkpoint every 60 ticks. It holds Netcode's desync digest (`NetDesync.digest`, what online play compares), the gameplay `SimHash`, a rolling digest of every tick's feed and effects, and every fighter's x and y as raw bytes.

## What was played

The report is `net/tools/two_pc_check.gd`'s, plus one match. Each build plays all three matches in one process, the way the game's host does (one state, a new match on it):
- **A:** seed 77, the sim's AI against itself, 3,600 ticks, planet 7 (generation 3, the whole planet). A scripted turn of the line every 300 ticks.
- **B:** seed 78, a `NetBot` against the AI, 1,800 ticks.
- **C (added):** seed 79, a two-seat Pile-On as Orb's build plays it over the network (`NetTrial.pileOnSetup`), two `NetBot`s brawling, 1,800 ticks. This is the mode LAN and online play use.

That's 7,200 ticks a build. The two states hold the same sim switches: among the trial rows they differ only in music. So their reports are identical, native and web. Main's Pile-On rows of 12-20 (juggle, knock and the rest) aren't landed yet, so they aren't in it.

## How

- **The harness:** `twopc_play.gd` is a copy of `two_pc_check`'s `play` and `_match` with a match C added. It can yield to the frame every 60 ticks so the page stays live; 0 never yields.
  - Native runs it with no yields (`twopc_native.gd`). The web build runs it as its main scene (`twopc_web.gd`) and puts the report text on the page.
  - `tools/machine/capture.mjs eval` reads the text off the page, one browser at a time, with a 25-minute limit and Tools' CPU cap.
  - The scripts are here as `.txt` files so nothing in `docs/` is parsed.
- **The builds:** scratch copies of main. Each was put in its state with `tools/orb-state.mjs` (45 keys of 42 rows) or `tools/friend-state.mjs apply` (40 switches), then imported and exported with the project's own Web preset through `tools/godot-run.sh`. `tools/lib/export-guard.mjs` passed both pages.
- **The compare:** `cmp.mjs.txt`. The header's data, setup and build must match. Every line below `---` must match byte for byte. The read-only lines (cpu, os, timings, platform) are never compared.

## Speed

The mean tick, with the first tick's planet build as the worst, on a shared PC:

| State | Native | Web |
| :--- | ---: | ---: |
| Orb's | 2.9 ms | 3.5 ms |
| Friend's | 2.4 ms | 3.3 ms |

The web build ran on 4 of 16 cores under the launcher's cap, single-threaded. A snapshot's take and restore took about 1.5 ms on both.

These are readings, not a benchmark. Still, the browser costs about 1.2 to 1.4 times native per tick, and a rollback re-runs ticks inside one frame. At 400 ms ping (about 10 ticks behind), a long rollback would be roughly 35 ms of re-runs in the browser. That's for Performance to measure before web online play.

## How this sits beside Simulation's web parity

Simulation's `docs/architecture/web-parity.md` and its CI workflow (`.github/workflows/web-parity.yml`, on every change to `sim/` or `data/`) already prove main's data. That's the 45 golden keys and the switched-off extras, so the base question was answered in October.

This compare adds:
- the two states players actually get;
- the two-seat Pile-On;
- the netcode's own desync digest.

It doesn't cover:
- other browsers (Firefox and Safari);
- ARM (Tools' Mac check compares an ARM and an x86 machine on this same two-PC report);
- a web build with threads;
- another Godot version.

## If web joins desktop online: the rest, as a later park

This holds, so the remaining work is:
1. **Allow online on the web.** `NetWebRtc.available()` excludes the web today. In a browser, Godot's built-in `WebRTCPeerConnection` is the browser's own, so no add-on is needed: available when the page has `RTCPeerConnection`.
2. **The browser must accept our rebuilt description.** `NetOnlineCode.toSdp` rebuilds a short SDP from the code, and browsers are stricter about SDP than the add-on.
   - A page check that needs no network: `setRemoteDescription` with our offer and our answer, then `createAnswer`, in headless Chrome through the launcher, with no `setLocalDescription`, so no socket opens.
   - Edge cases: a Chrome offer's mDNS host candidates, which we drop anyway; its `a=max-message-size`; its `a=ice-options`.
3. **A CI row:** a native host (the add-on) and the web build in headless Chrome as the joiner, on the Linux runner, in the webrtc job. Exchange codes through a page hook, play a short match, and compare hashes. CI only, like every real WebRTC run.
4. **This compare as a standing check:** a page flag for the report scene (a Rendering grant on the boot route), and Orb's state added as a row of the web-parity workflow or as a CI row of mine, so a change can't break web against native silently.
5. **Speed:** Performance's frame time with web rollbacks at 120 ms and 400 ms.
6. **Legal:** the online code is an address on the web too (B3), and a web page that opens a peer connection may need its own wording.

Rough size: 1 and 2 are one sitting together, 3 is one, and 4 is one plus two grants (Rendering, Tools).
