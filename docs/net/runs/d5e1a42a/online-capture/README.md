# online-capture: Tools' two-sided capture (part (d) of the online plan)

Part (d) of `docs/net/plans/online-webrtc.md` (section 4), for Tools' friend-copy plan (section 3, row 12, step 3). A flash capture can now draw one side's screen of a network match, the host's or the joiner's, with the friend's presses arriving late and the game rolling back, as a player sees it. The second game runs inside the same program over a simulated link. No socket.

| File | sha1 | Owner | What |
|---|---|---|---|
| `online-capture.patch` | `4a6887bb500862d18091ec6aabf675127521855a` | Netcode | `net/lan.gd`: `NetLan.capture()`, `saveOff`, the drivers; `net/host.gd`: `bot` untyped, as NetLoopback's peers have it; new `net/tools/capture_check.gd` |
| `grant-rendering-flash-capture.patch` | `864953acfa23fc769c1a6bc7b7fdfc8a13da910b` | Rendering (a grant) | `render/tools/flash_capture.gd`: the page words `net=host\|join` and `ping=<profile>` |
| `grant-ci-capture.patch` | `c67dcc10ba260d29a1a0fb35a9511d1ac7f112a5` | Tools / EP (a grant) | `.github/workflows/ci.yml`: the check and its negative control in "Network checks 1 of 6", after the online code check |

**Landing order:** after `online-link` (`net/lan.gd`), so after the whole chain. The net patch and the CI grant land together (`check-scripts-table`). Rendering's grant can follow at any time after them. Each is 0 CRLF; all were cut on main f87c38216 with the chain.

## How it works

- **`NetLan.capture(gameHost, side, profile, seed)`.** Called once the match is built; it sets `gameHost.lan`.
  - `side`: 0 draws the host's screen, 1 the joiner's.
  - `profile`: a NetLoopback profile (`p80j`, `p200`, and the rest).
  - **The far game** is a second sim in the same program (NetLan's `lan-loop` mode), built from the same seed and setup.
  - **Both fighters are the game's AI sent as presses (NetAiDriver).** So the far side's presses arrive late and the drawn side predicts, misses and rolls back. With the AI inside the sim on both slots, every input would be known and nothing would ever roll back.
  - **The link's clock counts the game's ticks.** A capture steps far slower than play, so on the wall clock an 80 ms ping would be a fraction of a frame.
- **Nothing a capture doesn't need.** No match file or report is saved (`saveOff`). No checkpoint hash is kept, so no worker thread is used: that answers the web question, since a web build may have no threads. No socket, no window title.
- **Refusals.** It makes nothing, and says why in `NetLan.captureWhy`, for:
  - a side other than 0 or 1;
  - an unknown profile;
  - a match without v2 slots (the driver needs them);
  - the sim's own AI on a slot;
  - a match already on a link.
- **Rendering's grant.**
  - With the page words `net=host` or `net=join`, and `ping=<profile>` (`p80j` when none), the `plain` scene starts with both AI flags off and v2 slots, then calls `NetLan.capture` once its planet is built.
  - The page's `switches` say `net: "host p80j"`; any failure goes in `error`.
  - **Only `plain`:** every other scene writes into the sim (full ki, forms, tiers), which the far game wouldn't have, so the two would part. Any other scene with `net=` says so in `error`.
  - Netcode's script is loaded by path, so a build without `net/` says so too.
- **Tools' side.** The capture build packs `net/` without `net/tools/`, and Tools' capture tool passes the two words. My suggestion stands: `p80j` and `p200`, one clip each with `net=host` and `net=join`.

## Results

Run on main f87c38216 with the chain, `online-link` and this park, headless, one Godot at a time, below normal priority. Records in `docs/net/runs/f87c3821/online-capture/`.

`capture_check` passed, 0 failed, in 24 s. In every row the far game was reached, the AI played both fighters as presses, the two games agreed, and nothing was saved and no hash kept:

| Screen | Ping | Steps run (of 1,200) | Input delay | Ticks re-run | Steps held by the link |
|---|---|---|---|---|---|
| host | p80j | 1,172 | 2 | 605 | 35 |
| joiner | p80j | 1,172 | 2 | 498 | 60 |
| host | p200 | 1,156 | 4 | 929 | 22 |
| joiner | p200 | 1,156 | 4 | 717 | 22 |

The five refusals each made nothing and said why.

**Negative control: PASS.** At the `lan` profile (no delay) nothing rolled back on either screen, so the re-run rows failed, as they must.

**For part (b):** online play keeps the LAN's lead of 8 ticks. The link held the drawn game on 2 to 5% of steps at every ping, and as often with no delay at all (61 steps at `lan`, in the negative control). So these holds come from the two games stepping in turn in one program and from time sync, not from the lead. Nothing here says to change it; a real two-home run is the better measure.

Regression runs on the same tree:

| Run | Result |
|---|---|
| `capture_check` / `--negative-control` | 0 failed / PASS (above) |
| `render/tools/flash_capture.gd --check-only` (Rendering's grant) | parsed, exit 0, no errors |
| `lan_cards_check` | 0 failed |
| `transport_check` | PASS, 0 failures |
| `lan_check --ticks=1200` | 0 failed (696 s) |
| CI data job, node steps (with the CI grant) | 48 of 48 ok |

The whole chain, with parts (c) and (d) and every grant, also applies in landing order on main d5d1ebdad.
