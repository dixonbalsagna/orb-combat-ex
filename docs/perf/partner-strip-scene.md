# The partner strip in a network Pile-On: the smallest honest scene (on paper, 2026-12-21)

Performance and Platform, for the EP. Nothing here is built or run. A reading is wanted before the strip goes into the next copy.

## What the code says (main at e108b9ecd)

- A network PC draws **one full pane, never a split** (`split_rig.net_seat`), plus the strip while it is open.
- The strip is its own pane in its own viewport, drawn by the same `PaneWorld.render` as a full pane (`render/core/main.gd`, `make_inset`). In a Pile-On it poses all 13 bodies.
- **With Reduce flashing on, which is the default, it is a still** (`split_rig.gd`, "the partner inset under Reduce flashing"): drawn for two frames, then held (`split_view.gd` `inset_view`). Its cost is then **the opening frames only**. With Reduce flashing off it is a live pane for as long as it is up (about 1.5 to 5 s).
- It costs the drawing side only. It reads the sim and never writes it, so rollback work is the same with it or without.

## The scene

| | |
| :-- | :-- |
| **One program, no network** | A two-seat Pile-On on the LAN setup, with `net_seat` 0 set by a scratch hook, as `main.lan_start` does. A real two-PC match cannot run on one PC (no local ENet) and would add nothing to the strip's own cost |
| **The match** | City, medium, the next copy's switches, the pack up (13 bodies), scripted pads, 60 s after the warm-up |
| **The partner** | Put about 6,000 units away, so the strip draws another district (the worst honest case) |
| **The strip** | Forced open by the hook on a timetable (5 s in every 20 s, the first opening included), not left to the game's moments, which give too few open frames |
| **Arms** | **Shut**, **open, live** (Reduce flashing off), **open, still** (the default). The same match, so frames pair tick by tick |
| **The fill** | Pinned in all arms ([why](speed-rows-1-2.md)) |
| **Read** | Open frames less the same ticks shut: view update and frame, p50 and p95; **the first opening's frame**, which builds the strip's ground, on its own; each later opening's first frame |
| **Runs** | Three an arm, interleaved: about 15 minutes of quiet |

**It does not cover:** a second real PC, prediction and rollback (not the strip's, though they leave it less of the frame), how often the game opens it, or any machine but the development one.

## What it needs

| From | What |
| :-- | :-- |
| **Tools** | **A way through the window guard for a staged scene.** It opens a window for a built program only with `--bench` or `--write-movie`. Mine is a scratch release build with my own autoload that drives the match. I can pass `--bench` too, but that is a side door. Please either add a named flag to `programFlags` in `tools/machine/window-allow.json` (say `--staged-bench`), or say in writing that a scratch program with a driving autoload and `--bench` is within the rule. Nothing else: the time limit, the proof and the idle check serve as they are |
| **Camera** | A look at where I force the strip open (`split_rig.gd` `_pi_tick`), so the forced strip is the shipped one in size and framing |
| **EP** | Which switches the next copy has, `partnerInset` among them |

**Without Tools** the processor side can be read headless with the same scene (the graphics card took 0.07 ms of the frame in the plain bench), but not the upload, the composite or real frame pacing. I would report that as PART, not as the reading.
