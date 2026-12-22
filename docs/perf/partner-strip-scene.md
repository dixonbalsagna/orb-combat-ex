# The partner strip in a network Pile-On: the smallest honest scene (2026-12-21)

Performance and Platform, for the EP. **The hook and the runner are written; no run has been made.** The strip is out of the next copy (EP, 2026-12-21). This runs after that copy, on the strip as it then is.

## What the ruling and the code say

- Under Reduce flashing, which is on by default, the strip is **live** (`docs/design/rulings-2026-12-20.md` §8, amended 20 December). It is a still only with Reduced motion or Panel cut-ins set to Still.
- **The code at c78142026 holds it still under Reduce flashing** (`split_rig.gd`, "the partner inset under Reduce flashing"). Camera says the code is wrong and is being fixed. **The live arm is the one that matters.**
- The ruling's still changes at most once a second. The code draws a still for two frames and then holds it (`split_view.gd` `inset_view`).
- A network PC draws one full pane, never a split (`split_rig.net_seat`), plus the strip while it is open. The strip is its own pane in its own viewport, drawn by the same `PaneWorld.render` as a full pane, so in a Pile-On it poses all 13 bodies.
- It reads the sim and never writes it, so rollback work is the same with it or without.

## The scene

| | |
| :-- | :-- |
| **One program, no network** | A two-seat Pile-On on the LAN setup, with `net_seat` 0 set by a scratch hook, as `main.lan_start` does. A real two-PC match cannot run on one PC (no local ENet) and would add nothing to the strip's own cost |
| **The match** | City, medium, the next copy's switches, the pack up (13 bodies), scripted pads, 60 s after the warm-up |
| **The partner** | Put about 6,000 units away, so the strip draws another district |
| **Forced open** | 5 s in every 20 s, from 10 s in. Camera's line: at the top of `_pi_tick`, just after `var P`, call `_pi_open(["timing", "awesome", 3, null, P], ...)`, set `dur` to 5, and return before the rest of the function, on every tick in every arm, so the game's own strips do not open and the early endings do not shut this one. The side is the shortest way to the partner, the band by `_top_band_fits()` |
| **Arms** | **Shut**, **live** (only the strip's `still` changed, at the line Camera named; Reduce flashing stays on, since turning it off would change every other effect) and **still** (today's build) |
| **Held the same in every arm** | No landscape shot (`landscape` false), your own strips off (`panel_mode` "off"), the ground's fill pinned ([why](speed-rows-1-2.md)) |
| **Dropped from the reading** | Ticks whose main camera (x, y, zoom) differs from the shut arm's, and ticks where the flash register refused the strip (`_panel_blocked`). Both are counted and printed |
| **Read** | Open frames less the same ticks shut: processor frame, view update and frame to frame, p50 and p95; frames missed at 60; each opening's first frame on its own |
| **Runs** | Three an arm, interleaved: nine runs, about 12 minutes of quiet (an estimate) |

**It does not cover:** a second real PC, prediction and rollback (not the strip's, though they leave it less of the frame), how often the game opens it, or any machine but the development one.

**The rule for it (EP):** if the live strip costs a dropped frame at the 60 limit in the Pile-On, the number goes to the EP, who decides whether it ships on, still-only or off.

## The commands

Any time, into a new scratch folder (the copy's switches go in as `--set file:key=value`):

```
node docs/perf/tools/pileon-chase/strip-bench.mjs prepare --dir <new folder> --rev <commit>
```

In the quiet window, once Tools' flag is in the guard's list:

```
node docs/perf/tools/pileon-chase/strip-bench.mjs run --dir <that folder> --out <new folder> --window
```

Without `--window` it runs headless: the processor's side only, not the upload, the composite or real frame pacing. That is PART, not the reading.

## Before it can run

| | |
| :-- | :-- |
| **Tools** | The `--staged-bench` flag in `tools/machine/window-allow.json`. It was not there on 2026-12-21, and I will not pass `--bench` in its place |
| **The strip itself** | Camera's fix and Netcode's line. The hook patches exact lines of `split_rig.gd` and stops with an error if they have moved. If the fix puts a Panel cut-ins test ahead of the forced call, the hook's "your own strips off" has to be done another way |
| **The EP** | The next copy's rows |
