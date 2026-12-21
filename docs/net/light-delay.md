# A Light copy's input delay (Netcode, 2026-12-20)

On the EP's brief, from Performance's Light budget (`docs/perf/light-setup-2026-12-20.md` §3b).

**The rule.** A Light copy proposes an input delay of 3 ticks at the hello when the link's high round trip (the 75th percentile of its pings) is 80 ms or more:
- On a LAN, or a faster link, the delay stays at 2.
- It never asks for 4 on its own account. That's the EP's cap: 4's +33 ms response for both players is too much felt cost, and the rest of the saving comes from Simulation's body slimming.
- It never lowers what the usual rule picks. A very slow link still gets the delay its rollbacks need, as it does for anyone.
- Saves stay at every 2 ticks (`NetLan.SAVE_EVERY`). Fewer saves cost more than they save, because a re-run tick costs about two saves.

**Who is a Light copy:** a PC whose frames are capped at 30 or under (`Engine.max_fps`, which Performance's Light setup sets to 30; `NetLan.lightCopy`). That's when a frame runs two ticks and a rollback lands inside it.

**How:**
- `NetLan.helloOpts` gives the hello `{"light": true}` on such a PC, beside `--lan-delay`'s floor.
- `NetDelay.choose` applies the rule (`LIGHT_RTT_MS` 80, `LIGHT_DELAY` 3).
- The hello takes the larger of the two PCs' proposals, as it always has. So the delay is the match's, and **both players feel it: +17 ms at 3.**

**Why 3.** Measured in scratch: a 30 fps PC with a 60 fps partner, a dense Pile-On in Orb's state. The cost is the sim and netcode work in one Light frame, on this PC; about 2.5 times that on the laptop class.

| Link | Delay 2 (mean / p95) | Delay 3 (mean / p95) |
| :--- | ---: | ---: |
| 80 ms ping | 5.3 / 6.9 ms, a rollback in 36% of frames | 3.7 / 4.4 ms, 4% |
| 120 ms ping | 7.3 / 12.2 ms, 58% | 5.7 / 10.4 ms, 42% |

The frame's own two ticks are 3.5 ms of that.

**Checks:** `net/tools/delay_check.gd`.
- The rule's rows: 2 on a LAN and at 60 ms, 3 at 80 and 120 ms, never above 3 and never below the usual rule across a grid of links and devices, and `maxDelay` holds over it.
- The wiring: only a 30 fps cap makes a Light copy, and `--lan-delay` is kept beside it. Two handshakes over a 120 ms link, one of them a Light copy's, agree on 3; on a LAN, on 2.
- Its negative control adds a chooser that drops the Light option, which must be caught.
