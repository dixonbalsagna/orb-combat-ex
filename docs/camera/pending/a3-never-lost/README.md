# Parked: never lost (a3-never-lost)

**HELD: rule 1 doesn't land (the EP, 2026-11-28, ADR 0010).** Do not apply these patches.
- In a city fight (ai-3-reduced) the first cut drew the pair at about 0.2 of the height, with ground filling two thirds of the frame. The EP's fix (a) let the rule act only over an empty background (nl3i, nl3j in the records), and that left the city untouched.
- But over open sea (scratch page word `seastart`; stills `docs/camera/img/default-view-stack/never-lost/sea3-*`, 600 to 900), main already shows the sea's drawn edge at the fighters' feet. The rule pushed the pair into the top third, with empty sea under it.
- Rule 1 aims at the surface under each fighter, at his own depth. On the globe that sits below the horizon players read, so the probe's "ground off" never matched what's drawn.
- The EP is asking Orb where they lost their fighter. Scratch trees q3, q4 and s4 are kept.
- The patches here are an earlier cut (nl3e).

Camera, 2026-11-28, brief 3, with the EP's calls. This answers Orb's 0.1.1 note that with no city or anything behind them, it can be very hard to tell where your fighter is. With this park, a fighter near the ground or the sea keeps the ground line in his view.

**Behind a flag.** The rig's `never_lost` is off by default (`SplitRig.never_lost_default = false`). The game turns it on from UI's flag `camera_never_lost` (off on main, on in Orb's build) through Rendering's one line in `main.gd`. With it off, the camera is main's, tick for tick (the digest below).

**Apply on main** (checked on 3311b545), from the repo root, each with `git -c core.autocrlf=false apply`:
1. `a3-never-lost.patch` (sha1 24e8e3a2, 485 lines). Camera's files: `data/camera/swing.json`, `render/camera/camera_params.gd`, `split_rig.gd`, `split_view.gd`, `tests/own_pane_check.gd`, `tests/split_sweep.gd`, and the new `tests/never_lost_probe.gd`.
2. `grant-tools-schema.patch` (161048ac). **Tools' file:** `tools/schemas/camera-swing.schema.json` gains `neverLostGroundBH` (0 to 40).
3. `grant-rendering-main.patch` (385ca2e6). **Rendering's file:** one line in `render/core/main.gd`'s `_sync_split_options`, `split_view.set_never_lost(UiData.feature("camera_never_lost") or SplitRig.never_lost_default)`.
4. Then, if wanted, `../a3-struggle-view/a3-struggle-view.on-never-lost.patch` (1ded8123).

## Needs from UI (via the EP)

- `ui/data/features.json`: a row `camera_never_lost`, off on main, on in Orb's build.
- `camera_split_line` defaults to `"sooner"` when `camera_never_lost` is on (rule 4: a far pair splits sooner, so each fighter has his own view). A player's own choice still wins.

## The rules

| Rule | What | Where |
| :--- | :--- | :--- |
| **1. The ground line stays in view** | A fighter within `neverLostGroundBH` body heights of the surface (8, the EP's call; the ground, or the sea's top over open water) has that line 6% above the bottom of his view. Every head stays under UI's clear zone at the top (0.19 of the height; in a pane, his anchor stays under it with 1.6 body heights over him). To fit both, the view first widens, never under the fighter-size floor (`R_FLOOR`), then raises its aim. It fades in from the band's top down to 75% of it, so climbing through the band is no step. | the one view's aim and zoom, each pane's anchor and zoom target |
| **2. The horizon when high** | Nothing built. It already holds: Rendering's far edge is never off a straight-on view (the probe counts 0 ticks). | |
| **3. A pan cap and a fast parting split** | Built behind `never_lost_pan`, **off even with the flag** (the EP's call: held for Combat's pace work). Flight speed is untouched. | the scroll governor |
| **4. Split sooner** | UI's default, above. | UI |

**How it moves:**
- Rule 1 works on the targets, so the rig's own eases and comfort limits carry it.
- Its own reframing moves the picture at most 0.3 screen heights a second (`NL_PAN`), in the one view and in each pane. While it switches off (in a launch, a rush, an angle or the rig's own shots), it moves at three times that, so it leaves those framings quickly but never in a step.
- It does nothing in a match's first 3 s (`NL_FROM`); the opening's framing is Orb's own question.
- With the flag on, a one view whose height target jumps in a tick (`NL_YJOLT`: the sim moves a body hundreds of units at once, as in a grapple's lock) eases to the new height instead of leading into a step.

**The order is widen, then raise** (option (a)). The floor stops the widening early at fight zoom, so in practice a pair 5 to 8 body heights up is drawn higher in the view, with more ground under it. A smaller band (`neverLostGroundBH`, data) is the lever if that reads as too much ground.

## For Rendering (the EP's call)

Over open water the line kept in view is the sea's top. How the near sea surface reads (whether it is clearly a surface at fight zoom) is Rendering's.

## Proof

Records: `docs/camera/runs/16cf8a82/a3-never-lost/readings.txt`, and the build scripts beside it (`never_lost3.py`, then `nl3c_fix.py`, `nl3d_fix.py`, `nl3e_fix.py`). Every run went through `tools/godot-run.sh`.

- **The probe** (`never_lost_probe.gd`, seeds 3 and 10, ocean flight, the rig as shipped, Reduce flashing on). The ground line was off screen on this share of a low fighter's ticks:

  | | Seed 3 | Seed 10 |
  | :--- | :--- | :--- |
  | Main | 89% | 77% |
  | With the park | **27%** | **16%** |

  - The horizon is never off screen, and no tick has neither line on screen.
  - Pan: p99 is unchanged (1.85 and 2.56 widths a second).
  - The remaining misses are where the head rule and the pane floor win, worst 0.53 and 0.88 of the height past the edge.
- **The flag off:** the camera digest matches main's on every tick of ai:1, ai:4, collapse, mashcity and signaturecity, in both modes.
- **The flag on:**
  - All 17 camera checks pass (launch_shots 887 checks), as do split_sweep at standard, sooner and later, own_pane at both, and the pane, seam and determinism gates.
  - split_sweep with `--budget=off` fails the same 4 rows it fails on main (fold, many bodies tag x2, real match 17). That mode isn't calibrated.
- **Stacked with a3-struggle-view, the beam trial on:** struggle_view_check, flight_shots, launch_shots, own_pane and split_sweep pass.
- **Collapse** (medium, worst of 4, the flag on), both pass:
  - normal: area-15% **2**;
  - reduced: **2.5**.
- **Two reds were found and fixed on the way:**
  - collapse normal first read area-15% 4 at tick 249. The rule's half-second ease pulled a locked brawl at zoom 1.4 down 0.57 of the height, at 1.7 heights a second. The fix is the 0.3 heights a second pace.
  - launch_shots' AI fight 3 jolted 0.24 of the width. A grapple's lock moves a fighter 300 units in a tick, and with the rule on, the split opens one tick later, so the one view led into the step. The fix is the unled height jump. Collapse's camera is identical before and after this fix, so its readings stand.

## The look (`docs/camera/img/default-view-stack/never-lost/`, ignored: fighters)

LOOK_PENDING

## Risks

- **The view sits lower near the ground.** Over a plain or the sea, the low fighter is drawn higher in his view, with more ground under him. That's the point, but it changes the default look when the flag is on, so Orb judges it in play.
- **It doesn't catch every tick.** A fighter skimming the sea with the pair far apart can still lose the line, where the pane's floor wins. The next lever would be rule 3's split (held).
- **A body moved at once** is now eased to over about a quarter of a second in the one view with the flag on, not met in a tick.
