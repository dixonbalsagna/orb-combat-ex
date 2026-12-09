# w11-target-frame, cut 2: what gates switching it on

Camera, 2026-12-09.

**Base:** cut 1 (`docs/camera/pending/w11-target-frame/`, in the EP's landing tree, switch off).

**Patch:** `w11-target-frame-cut2.patch` (sha1 d1915d690c09cc254a1f5ee613e004757b3fbf1c, sha256 8be60e0a…) goes on top of cut 1, with `git -c core.autocrlf=false apply`.

**Files:** `render/camera/split_rig.gd` +61 / −21, `camera_params.gd` +1, `render/camera/tests/target_frame_check.gd` +178 / −7. Camera's files only, so no new grant. The switch is still `pieces.hordeTargetFrame`, off.

The stand-in's points, in order:

| Point | What changed | Row (`target_frame_check`, now 22 checks, 0 failed) |
| :-- | :-- | :-- |
| **P1** During a blow, hold the target only | With a blow in hand (the seat's `hd.at` set, the sim's own mark of a blow on its way, as Encounter's `_setTarget` reads it), the rig takes no would-be pick, and a held one is dropped at once. A mid-blow face press is a kept press that never re-picks, so the picture holds the target only. | **blow:** mid-lunge at the target 12 bh off, the stick pushed back at a body 14 bh the other way: that body's held weight stays 0 on all 20 ticks the blow is in hand. 0 cuts. |
| **P2** Each body pulls by its own weight, in and out | Each body has a held weight, `_tgf_hw`: up at `TARGET_RATE` while a seat holds it, down at `MANY_RATE` once none does. `_target_keep` pulls the kept span past the seats by each body's own weight (at most its framing weight), not by the largest weight among them. A new far pick at a tenth of its weight pulls a tenth of the way; a released one lets go as its weight falls, never on the same tick. | **keep:** one view, one player, the target 3 bh one side, the stick held 30 ticks at a body 15 bh the other side, then let go. Step 0.063, jolt 0.039, 0 cuts. While held, the focus only goes its way (out to 3.69 bh, never back more than 0.04 bh), then eases back over 90 ticks as the weight falls. |
| **P2** (b), and the sway question | A new would-be pick is held only once the sim has said it for `TARGET_PICK_DWELL` 10 ticks. Before the dwell, P2's own-weight pull alone still moved the focus 2.7 widths in the rock row: that was the sway. The dwell takes it to 0.013. | **rock:** the stick rocked between bodies 15 bh off on either side every 8 ticks for 2 s: the focus travels 0.013 widths (bound 0.5), step 0.005. |
| **P3** a played seat | Measured, nothing to change. | See below. |
| **P4** never move to a new body during a hit's freeze | While `S.dirS.stop` is set (the sim's hit-stop), the held set and its weights wait. | **freeze:** the target changes as a freeze starts: for its 14 frozen ticks the new target's held weight stays 0 and the old one is held; after it, the new one comes in. |
| **P5** the bottom margin at tick 36 | Nothing to change. The player's chest is at 0.88 of the height, which is `VKEEP_BOT`, the one view's own floor for every pair (the split opens past 0.96). The frame can't put him lower. | — |

**What the dwell costs, and the S9 row.** With the stick on the press's own tick, S9 is as cut 1: in your picture 15 ticks after the change, against 18 off. With the stick pushed first, the pick now needs its 10 ticks, so the row's lead is 30 ticks (half a second) instead of 20:
- your pane holds the body at full weight from tick 18, before the press at 30;
- it is in your picture the last 10 ticks to the landing;
- out 8 ticks from the press to the landing, against 16 off.

Between the press and the landing it sits at the panes' divider while the pane widens at its eased rate. Cut 1 drew it just inside the divider before the press; with the dwell it is just outside. That is the margin a faster zoom-out would buy, and it isn't taken (Orb's easing rule).

## P3: a played seat (`docs/camera/runs/5806fbb9/w11-target-frame-cut2/tf_play_probe.gd.txt`)

Pile-On with the kept target on and seat 0 played by a scripted pad, 3,600 ticks, the rig stepped with the switch off and then on. It is the same match both ways: the sim's hash matches every 600 ticks.

| Pad, seed | Travel off → on (widths) | On's zoom under 0.75 of off's | Least ratio | A held body past 8 bh | A target held |
| :-- | :-- | --: | --: | --: | --: |
| gate (horde_check's pad), 39 | 32.04 → 32.29 (+1%) | 0 ticks | 0.98 | 1,325 ticks | 2,197 ticks |
| gate, 41 | 30.20 → 30.07 | 0 | 0.99 | 1,368 | 2,247 |
| hunt (the stick at the nearest body, X every 20 ticks; every 150 ticks the stick at the farthest for 40), 39 | 26.83 → 26.79 | 0 | 0.99 | 1,424 | 2,401 |
| hunt, 41 | 28.13 → 28.13 | 0 | 1.00 | 1,424 | 2,367 |

The rule engages on more than a third of the ticks, yet the picture never stays wide and travels no further. So the would-be pick keeps the weight cap it has, and the target keeps full weight.

## Proof

Records: `docs/camera/runs/5806fbb9/w11-target-frame-cut2/results.txt`.

The tree is main 5806fbb96 + Encounter's three parks + cut 1 + cut 2, with both switches off as shipped. All runs were below normal priority, with at most 3 Godot processes.

| Check | Result |
| :-- | :-- |
| Camera suite | 20 of 20 exit 0, with `target_frame_check` at 22 rows |
| split_sweep | passed |
| Rendering's gates | 26 of 26 exit 0; validate 0 |
| Golden | the same as main's |
| Encounter's horde_check | 179 checks, 0 failed |

Cut 2 applies cleanly on cut 1's proven tree and gives the cut 2 tree byte for byte. 0 CRLF.

## Look gate

Three before/after web pairs: the kept target on in both, the frame off against cut 2 on. Each is seed 39 in Pile-On, 1,200 ticks, both modes, one capture at a time. The scratch page words are in the records folder.

| Clip | Frames | Flash, before and after, each mode |
| :-- | :-- | :-- |
| Seat 0 idle (cut 1's look-gate clip) | **1,200 of 1,200 identical** | the same stretches; cut 1's extra stretch at 620 to 674 is gone |
| Seat 0 points at the farthest body within 17 bh for 30 ticks, then presses, every 150 ticks | **1,200 of 1,200 identical** | the same: FAIL 4 both |
| The S9 shape staged: a body held still 15 bh in front from tick 60, the stick at it, X at tick 100 | differ from tick 61, up to 25% of pixels at ticks 87 to 95 | **the same stretches, before and after**: FAIL 3.5 both, no new stretch |

**Why the first two are identical.** In normal play the 10-tick dwell almost always outlasts the far pick: by the time the sim has said the same body for 10 ticks, it is in reach and framed anyway. A headless replay of the idle clip on cut 2 gives the drawn camera off and on the same tick for tick. The rule only acts when a far body is pointed at and held, as in S9.

**The stills** (`docs/camera/img/default-view-stack/w11-target-frame-cut2/`, git-ignored: ticks 66, 80, 92, 100 and 112, and a GIF of ticks 55 to 140, both modes) show the staged pair's frames differing. They are not a clean look pair: my rough staging during the hover opening leaves the player under the bottom edge at tick 66 in both builds. The look pair for Orb is P5's clip, below.

## Before Orb's page (P5's note, not done here)

A one-view clip with the inputs drawn, pointing and then pressing at a far body. It needs a played seat in the capture (a scratch input script) and the inputs drawn (Tools' clip tooling).

The extra stretch at 620 to 674 is re-read with the frame on once the ground rebake has landed (the EP's item).
