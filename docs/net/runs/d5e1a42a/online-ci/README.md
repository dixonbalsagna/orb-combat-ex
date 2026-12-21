# online-ci: two games over the real add-on, in CI (part (c) of the online plan)

Part (c) of `docs/net/plans/online-webrtc.md`. It adds the first run of online play over the real WebRTC add-on. It runs **in CI only**, in Tools' `webrtc` job, after "The add-on loads". Two peer connections on one machine open sockets, which on Orb's PC raise the firewall prompt, as `enet_check` would. On this PC the new check was only parsed (`--check-only`: Godot's banner and nothing else, so nothing ran).

| File | sha1 | Owner | What |
|---|---|---|---|
| `online-ci.patch` | `fed8ff40ee25bdcdfe9a59cf087e5e5d9517f4b6` | Netcode | new `net/tools/webrtc_check.gd` and `net/tools/log_mask.mjs`; `net/online_code.gd`: `localTest` |
| `grant-tools-webrtc-job-v5.patch` | `1af7b08d27c910550cae2d4ea53b51ddc53490fc` | Tools / EP (a grant) | Tools' v2 (`docs/tools/pending/online-ci-grant/`: the run under `timeout 420`) plus Legal's source check as the job's first step; `tools/ci-budgets.json` as in v2 |

**Re-parked 2026-12-20** after:
- **Legal's RL-438:** `localTest` is fine. A cheap source check that nothing outside `net/tools/` sets the test switches is now `log_mask.mjs --source-check`, run first in the job.
- **Tools' two asks:**
  - the needles file is opened at the start and each needle written as it's made, so a run that sticks or quits still leaves them;
  - the v2 grant with a 7-minute limit on the run.
- **`log_mask.mjs` without needles:** a run that left no needles file still has its output printed masked by the patterns, and fails.

The first patch's sha1 was 4680f767, and the first grant (f0390904) is replaced.

**v5 replaces v4 (a1a4c4d9), 2026-12-20 evening.** The same lines with no CR bytes: v4 carried 34, from a scratch base built with Git's line-end conversion on, and a check with `grep` missed them (Git Bash's grep doesn't count them; node does). The rebalance has landed (628fbae65): v5 applies on main 4242f086, before or after `grant-ci-capture.patch` and the web-online CI grant, and `ci-budgets-check.mjs` passes. 0 CR bytes, counted with node.

**Recut 2026-12-20: v4 replaces v3 (2d86f458), for after Tools' `docs/tools/pending/ci-net5-rebalance/`.** The rebalance changes `net-8`'s line in `tools/ci-budgets.json`, which is the context of this grant's `webrtc` line. v4 has the same added and removed lines as v3, cut on main 525d0b3de with the rebalance applied. It applies there, before or after online-capture's `grant-ci-capture.patch`, and `ci-budgets-check.mjs` passes with all three. 0 CRLF.

**Landing order:** after `online-link` (it uses NetOnline and NetWebRtc), so after the whole chain: UI's aura-step, big-planet-link, aura-hello, waves-hello, online-link. Both patches land together, because `check-scripts-table` refuses a new script that isn't in CI. Both are 0 CRLF and were cut on main f87c38216 with the chain.

## What CI runs

1. **First, before Godot is set up: the log mask's self-test and Legal's source check (RL-438).**
   - The self-test: codes, credentials, description lines and addresses are found and masked; a version, loopback, a C++ name and a plain line are left alone.
   - The source check reads every tracked `.gd` script. It fails if any line outside `net/tools/` sets `NetOnlineCode.localTest`, `NetOnlineCode.testBreak` or `NetWebRtc.servers`: by assignment, or by naming one as a string (`set("testBreak", ...)`).
   - Declarations, reads and comments are not sets.
2. **The two-game run:**
   - `webrtc_check.gd` runs under `timeout 420` (Tools' v2), with its whole output going to a file in `RUNNER_TEMP`, which the job never prints as it is.
   - `log_mask.mjs` then prints that output with every code, ICE credential, fingerprint and candidate address the run made masked. The run writes these to a needles file in `RUNNER_TEMP`, never uploaded. Any description or candidate line, and any IPv4 address other than loopback, is masked too.
   - The step **fails on any of them** (the EP's decision; Legal B3). It never prints what it masked.
   - `gate.mjs --verdict --log` then checks the same output for script errors and the check's verdict.

`webrtc_check.gd`:
- **No address server:** `NetWebRtc.servers = []`. The two games meet on the runner's own addresses, which only here the codes may carry and accept: `NetOnlineCode.localTest`, a CI check's only, never set by the game.
- **It passes only if:**
  - the add-on is loaded;
  - the host's code and the joiner's reply are made, and the two connect within 15 s of the reply's paste;
  - a game packet and a handshake packet cross both ways through `NetWebRtcTransport`;
  - two NetHosts play 600 ticks over the link and agree tick by tick (digests matched, no desync);
  - a packet that isn't the game's ends the link (Legal B5);
  - a reply pasted **10 s** and **30 s** after it was made still connects.
- **Measured, not gated:** a reply pasted **60 s** late is reported with when the joiner's side gave up, if it did. It prints no code.

The job's limit stays 15 minutes. Its expected time goes from about 3 to about 6 minutes: the late pastes alone wait 100 s.

## The late paste: what we'll learn, and the fix if it's short

The joiner's WebRTC starts its connection checks as soon as it has the host's offer. The host's side answers only after its player pastes the reply, one chat message later. If the joiner's side gives up first, the swap fails.

From the add-on's library (libjuice) as I understand it, though not yet measured:
- each check is resent for about 40 s;
- the connection is called failed about 30 s after every check has failed;
- the host's own checks, once it has pasted, can still revive a pair before then.

That would give a window of about a minute. The CI run measures the timers. It **can't** measure home routers: the runner has no NAT, and a home router also drops the host's checks until the joiner has sent toward the host.

The EP's direction is to fix it in the swap, not by asking players to rush. If the 30 s row fails, or the 60 s one shows a window shorter than a chat message:
1. **Hold the host's candidates back on the joiner.** The joiner sets the host's offer without its candidates, so it makes its reply with nothing to check yet, and adds them through `add_ice_candidate` a fixed while later (about 20 s). The window moves later by that much, and a host that pastes early still connects, because its own checks keep going for about 40 s. It's one change in NetOnline, testable in this same CI row by pasting at 5, 30 and 90 s.
2. **If (1) isn't enough, a quick second try the game drives.** The add-on makes a fresh identity (credentials and certificate) for each peer connection, so a reply can't be remade for an offer the host has already used. The fallback is a failure card that makes a fresh host code at once, with a one-press Try again on both computers. Both players paste once more, so it's the last resort, not the fix.

Which one, if either, waits on the first CI numbers.

## Results here

Records in `docs/net/runs/f87c3821/online-ci/`.

| Run | Result |
|---|---|
| `webrtc_check.gd --check-only` | parsed: exit 0, no errors, nothing ran |
| `online_code_check` with `localTest` added | 73 checks, 0 failed; negative control PASS |
| `log_mask.mjs --self-test` | 7 checks, 0 failed (with the source check's two) |
| `log_mask.mjs --source-check` on main with the chain and this park | 1,271 scripts read; the switches are set only in `net/tools/` |
| CI data job, node steps (workflow checks, CI budgets, the script table included) | 48 of 48 ok |

**Not run here:** the two-game run itself. Its first run is CI's, on the push that lands this. Read the `webrtc` job's step and its "measured" line.
