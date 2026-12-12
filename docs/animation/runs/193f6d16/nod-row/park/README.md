# nod-row (Animation, 2026-12-12): the nod row reads the nod; the two fall rows follow the body

One patch, `nod-row.patch` (`render/anim/tools/anim_check.gd` only; test changes, no render or data change). Cut on main 193f6d161 (gap-125 landed, c67f2e4cd); applies to it, 0 CR bytes. Three hunks:

1. `_test_target_body`: the "change to a body at the same pitch still shows" row reads the nod, with a control (below).
2. `_test_horde_poses`: the two fall rows ("a launched pack body stays limp", "a sent pack body is down") are restaged to follow the body, and run with Pile-On fall flight off and on.
3. New helper `_hz_fall(flight, w, n)` for hunk 2.

## Run: 2026-12-12, on main plus this patch (EP's Godot window)

- Full `anim_check`: **passed, 12070 checks, 0 failed** (one process, below normal).
- First try failed to compile: my control variable `ctl` clashed with an existing `ctl` in the same function. Renamed `nod0`. The earlier version of this park (written without a run) would have broken `anim_check`; this one replaces it.
- Not run this window: horde_draw, joint/held/lead scans, determinism, golden. The patch touches the test script only (no render, data or sim file), so none of their inputs change.

## The nod row

Simulation found the head bone turns 0.255 rad even with the nod at 0, over the row's 0.03. The row now reads the gaze's dip under its own target (`gaze.y` against `to.y`, over the change's ticks): at least half the data's nod, and the data's nod at least 0.05 so a data of 0 can't pass quietly.
- Clean: the gaze dips **0.120** rad (the nod 0.12); control (nod set to 0 for the same staging, then put back): **0.0000**.
- Fault put back (`target.nod` = 0 in the data): the row fails, dip 0.000, the head still turning 0.196.

## The two fall rows (anim_check.gd:7037 and :7061 on main)

With flight on, `DirHorde._fell` carries a sent or launched body to a flight slot at once and refills its place, so the old rows (slot 2) read the refill. `_hz_fall` keeps the body (the object) and finds its slot each tick (`S.fighters.find(body)`), then reads its marks and phase there. The rows run once with `hordeFlight` false and once true, and also require that the body ended in a flight slot exactly when flight is on (so a staging that silently didn't carry fails).

| | flight off | flight on |
|---|---|---|
| launched: ticks fallen (16 wanted) / highest head (16 or lower) | 20 / 7.3 | 20 / 7.3 |
| sent: ticks fallen (4 wanted) / head on the last tick (40 or lower) | 5 / 26.8 | 5 / 26.8 |

Fault put back (the fall pose switched off, `RenderAnim.horde_poses = false`, standing bodies): all four rows fail, flight off and on (heads 39.1 and 64.7).

**What these rows do not catch:** I also dropped the carry handover (`RenderAnim.horde_carry` made a no-op). The four fall rows still pass, because the animator's state is keyed by the body, not the slot; the handover only fixes the slot-bound bits (version, seed slot), and those are what the "horde carry" rows read. So the fall rows prove the limp pose follows the body into a flight slot; the carry rows prove the handover. I did not make the fall rows lean on the handover.

The scratch runs used a trimmed copy of the script with fault switches; none of that is in the patch.
