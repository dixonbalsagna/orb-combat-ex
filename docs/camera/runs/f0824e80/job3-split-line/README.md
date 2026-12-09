# A2 job 3: the later split line under Reduce flashing (2026-12-09, on f0824e807)

**Verdict: no park.** The later split line brings no clip under the line. One clip improves, one gets worse, two don't change.

## The lever

When Reduce flashing is on, a Standard split line acts as Later (`R_SPLIT` 0.055 becomes 0.040). The panes split later and merge sooner. The change is three lines in `split_rig.gd`, plus a data piece and a schema row: see `reduced-split-later.diff.txt`. It is kept here for the record and is not parked.

## Headless pass (41 clips, `headless-w0-vs-w5.txt`)

| Measure | w0 shipped | w5 later |
| :-- | --: | --: |
| Split ticks | 14,186 | 11,814 |
| Seconds over 1 width/s | 184 | 171 |
| Seconds over 2 width/s | 69 | 66 |
| Off-screen fighter ticks | 2,808 | 2,853 |
| Cut ticks | 35 | 38 |

## Pixel reads (locked Reduce mode, four seeds, `pixels.txt`, `stretches.txt`)

| Clip | Shipped | Later | What moved |
| :-- | :-- | :-- | :-- |
| ai-39 | PASS 2 | PASS 2 | nothing (read once) |
| ai-43 | FAIL 3.5 | FAIL 3.5 | the 18 s stretch is unchanged. At 1024x768 the reading goes from PASS 2 to 3: a new stretch at 28 s, where the merged frame now chases a fight the panes used to split |
| ai-PROTAGONIST-REFERENCE-8 | FAIL 4 | FAIL 3.5 | the 43 s stretch goes 4 → 3.5 (the frame stays merged, so pane 0 travels 0.029 → 0.016 of the width a tick). The 27 s stretch is unchanged |
| ai-RIVAL-REFERENCE-29 | FAIL 3.5 | FAIL 4 | the same 59 s stretch in both builds (the split line has no part in it). One reading size goes 3.5 → 4 |

Where nothing changed, the frames were identical, so the reads were the same frame for frame. Every difference in the table comes from the change.

## What the stretches the split line can't reach are (`stretch-motion.txt`)

The stretches that stay over the line in both builds (ai-8 at 27 s, ai-29 at 59 s, ai-43 at 18 s) are **rush chases in a merged or solo frame**, not split panes:
- rushes run on 15 to 38 of about 80 ticks;
- the frame moves up to 0.08 to 0.17 of the width in one tick.

So the F kind, the fast free-flight clips, mostly fails on the shared frame chasing a rush. Moving the split line can't reach that.

## Tools

The probe and the analysers are as in `../../b2f45a59/job3-motion/`. `win.py.txt` summarises the camera over a window of ticks.
