# web-online: online play in a browser build, behind a switch that stays off, and the page check (Netcode, 2026-12-20)

**What it's for:** steps 1 and 2 of the plan in `docs/net/runs/a098dfbf/web-vs-native/README.md`, on the EP's brief:
- online play in a browser build behind a switch that stays off in Orb's and the friend's builds;
- proof that headless Chrome takes the descriptions our codes rebuild, with no network.

Steps 3 to 6 come after the pre-alpha. Legal needs a row before any browser peer connection is shown to a player. How it works: `docs/net/web-online.md`, in the patch.

| Patch | Owner | sha1 | Files |
| :--- | :--- | :--- | :--- |
| `web-online.patch` | Netcode | `a75acc6df67fa8cc026ca80055a51fd096a88fc4` | `net/webrtc.gd` (webOn, webBuild, isWeb, the web path in available), `net/lan_link.gd` (lan_available), new `net/tools/web_online_check.gd` + uid, new `docs/net/web-online.md` |
| `grant-tools-ci-web-online.patch` | **Tools (needs its OK)** | `eff4197c62cc140430041f029f8148367dd34dd6` | `.github/workflows/ci.yml`: four steps at the end of Network checks 3 of 6 (the switch and its control; the page with local descriptions and its control), the job's name and budget note |

**Landing order:** after `online-link`, since it edits `net/webrtc.gd`, which online-link adds. That means after the whole chain: UI's aura-step, big-planet-link, aura-hello, waves-hello, online-link.
- It applies before or after `online-ci` and `online-capture`.
- Its CI grant applies before or after online-ci's `grant-tools-webrtc-job-v5.patch` and online-capture's `grant-ci-capture.patch`.
- Both land together: the check-scripts table refuses a new check with no CI line.
- Cut on main 4242f086. 0 CR bytes, counted with node.

## What changes for a player

Nothing. `NetWebRtc.webOn` is off in code, not in the trial list, so no build's switches reach it. And `render/core/main.gd` makes no network link in a browser build at all. Turning it on later takes three things:
- Legal's row;
- Rendering's link gate in `main.gd`;
- UI's web cards (Online only, since `lan_available()` is false in a browser).

## Checked (scratch copies of main 17e5eeb55 and 4242f086 with the chain and this park; one Godot and one browser at a time, Tools' launcher)

- **The switch rows:** 6 ok. Off as shipped. A web build can't play online with it off, can with it on, and never offers the home network. A native build is as before. The control (the default read as on) was caught.
- **The page,** in HeadlessChrome 159 on Orb's PC, with no local description set, so nothing gathered and no socket opened:
  - Chrome took all five rebuilt offers: IPv4; IPv4 and IPv6; four candidates; IPv6; the mid `data`. It answered each with the role `active` and the mid echoed.
  - Each answer read into a reply code that keeps its fields, and only the two public candidates of a trickled set (the mDNS name and the TCP candidate are left out).
  - Chrome's own offer read into a 133-letter host code.
  - The control was refused and caught: an offer with its fingerprint dropped ("Called with SDP without DTLS fingerprint").
- **The rebuilt answers** (`?local=1`, `--local`) were not run here: setting a local description gathers. They run on CI's Linux runner, and are unproven until that first run.
- **The session in a browser** (a scratch measurement; the harness is in the records):
  - Two loopback peers at 120 ms ping, a two-seat Pile-On, 900 ticks, with the LAN game's lead and saves and the checkpoint hashes on the worker pool.
  - The single-threaded web build gave the same 30 checkpoint hashes and final hashes as native, with the same rollbacks (333 and 363) and no desync. The only difference was the launcher's trailing newline.
  - It took 23 s against 13 s native. So `NetSession._hashLater`'s worker jobs complete in a build without threads.
- **`lan_cards`:** 0 failed, with the chain and this park.
- **Data job:** 48 steps, 0 failed, once the chain's own terms change had its pseudo-locale rewritten (`node tools/l10n/pseudo.mjs --write`, as landing the chain does). This park changes no text.
- Records: `docs/net/runs/17e5eeb5/web-online/`.

## Not covered

- **Our rebuilt answers in a browser:** CI's first run, as above.
- **A real connection,** a native host against a browser joiner: step 3, CI only.
- **Firefox and Safari:** never run.
- **Speed:** the web session took about 1.75 times native here, with two sessions in one page. Performance's frame time with browser rollbacks is step 5.
