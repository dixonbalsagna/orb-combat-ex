# crash-boxes: a Windows crash box the exit code does not show is now written down (Tools, 2026-12-22)

Patch: `crash-boxes.patch` (sha1 78164d7a5fa9dc0c0afb5e16dfbd71fe57dc6596). Tools' files only. Made on da6807dc2.

- **After every run** on a person's Windows PC the launcher reads Windows' System log (Application Popup, event 26) for a box from the engine or a built game, and writes each new one to `crashes.log` with every run open at that moment. Costs about 0.3 s a run.
- **`--status`** looks back a day, so a box from a start outside the launcher is listed too ("no launched run").
- **The window starter** sets the no-box error mode itself before it starts anything.
- `ORB_BOX_CHECK=0` turns the check off; CI is never asked.

Tested from this patch on a clean clone: turnstile self-test 92, window guard 47, check-scripts table clean. The box lines are tested with made-up events; reading the real log returns the four boxes. No fault was raised.

## The four boxes: what is known

| Box (local) | All four |
|---|---|
| 12-21 21:33:05, 12-21 22:21:37, 12-22 10:17:48, 12-22 14:51:49 | `Godot_v4.7.2-stable_win64.exe`, 0xC06D007F at the same address, which is inside `KERNELBASE.dll` (where a raised exception is reported from) |

- The code is "function not found in a library loaded on demand". The engine program has **no** such library of its own, so it is one loaded into it. Windows' error reporting is off on the development machine: no dump, no other record.
- **No run is proven.** Every session's commands, background ones included, were matched to the four times: several were open each time, and nothing singles out one kind.
- At 14:51:49 the import of thrKorb had ended at 14:48 and the next import began at 14:51:52, after the box. A script had been stopped at 14:49:28 by ending its shell only, which can leave its engine running; not shown to be the one.
- **The error mode** was read on running engines (console wrapper and real engine: both bits set) and measured after `cmd start` (set). The only known start without it is from PowerShell with no shell between; no command of any session since 12-21 did that. So the mode cannot be named as the cause, and it cannot be promised that the box will not return.
- The game Orb plays is another program, and every box in the past seven days names the engine.
