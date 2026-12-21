# light-delay: a Light copy proposes input delay 3 on links of 80 ms and up (Netcode, 2026-12-20)

**What it's for:** the EP's brief, from Performance's Light budget (`docs/perf/light-setup-2026-12-20.md` §3b) and Netcode's measurement. A Light copy is capped at 30 fps, so a frame runs two ticks and a rollback lands in it. Delay 3 cuts that most at the least felt cost.
- It proposes delay 3 when the link's high round trip is 80 ms or more, and never 4. That's the EP's cap: 4's +33 ms for both players is too much.
- A LAN stays 2. Saves stay every 2 ticks.
- How it works: `docs/net/light-delay.md`, in the patch.

| Patch | Owner | sha1 | Files |
| :--- | :--- | :--- | :--- |
| `light-delay.patch` | Netcode | `addbc666b4b18b1e689ce8f696c28ad376d994c6` | `net/delay.gd` (LIGHT_RTT_MS 80, LIGHT_DELAY 3, the opts "light" rule around the old chooser), `net/lan.gd` (lightCopy, helloOpts; `_open` takes the hello's options from helloOpts), `net/loopback.gd` (agree takes each peer's options), `net/tools/delay_check.gd` (the rule's rows, the wiring's rows, a third broken chooser), new `docs/net/light-delay.md` |

No grant: everything is in `net/` and `docs/net/`. The check already has its CI rows. Cut on main 3884c193e. 0 CR bytes, counted with node.

**Who is a Light copy:** a PC whose frames are capped at 30 or under (`Engine.max_fps`). Performance's Light setup sets that cap, and nothing in the game sets it today. So this changes nothing until Rendering builds the Light setting, and then needs nothing more from Rendering.

**For both players:** the hello takes the larger proposal, so a Light copy on an 80 ms or slower link plays the whole match at delay 3, +17 ms response for both. That's the cost the EP accepted.

**Landing order:** it applies on main before or after the whole frozen chain on these files: big-planet-link, aura-hello, waves-hello, online-link, online-capture, web-online, w14-escape-netcode (checked both ways).

## Checked (a scratch copy of main 3884c193e with this park; one Godot at a time, below normal)

- **`delay_check`:** PASS, 0 failures.
  - New rows: 2 on a LAN and at 60 ms; 3 at p80j and p120, not 4; the answer says the Light rule raised it; `maxDelay` holds over it; never lower than the usual rule and never above 3 on its own, over links from 0 to 400 ms on the reference and a x4 device.
  - The wiring: uncapped and capped-at-60 PCs aren't Light copies; a capped-at-30 PC is and its hello says so; `--lan-delay` is kept beside it.
  - Two handshakes over p120, one of them a Light copy's, agree on 3; without it, on 2. Two Light copies on a LAN agree on 2.
- **Its negative control:** 3 of 3 broken choosers caught, including the new one, which drops the Light option (3 failing cases).
- **Also passing:** `rollback_check --delay=auto` (lan, p120; 1,200 comparisons), `lan_cards` 0 failed, `transport_check`, and the data job (48/48).
- **`lan_check` not run.** No check passes `--lan-delay`, and with no flag and no cap the hello's options are `{}` as before. `lan_cards` ran `_open` cleanly.
- Records: `docs/net/runs/3884c193/light-delay/`.

## Measured before (scratch; the numbers behind the choice)

A 30 fps PC with a 60 fps partner, a dense Pile-On in Orb's state. Sim and netcode cost per Light frame on this PC, mean / p95; about 2.5 times that on the laptop class.
- **80 ms:** 5.3 / 6.9 ms at delay 2, 3.7 / 4.4 ms at delay 3.
- **120 ms:** 7.3 / 12.2 ms at delay 2, 5.7 / 10.4 ms at delay 3.
- Saving every 3 or 4 ticks was worse in every case.
