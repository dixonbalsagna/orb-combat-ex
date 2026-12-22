# The wide beams after VFX's cut, and what to cut next (the beam-width cost)

Performance and Platform, 2026-12-02, for the EP (next-jobs Performance 1). Read in the EP's quiet window on four web builds of eed10810: **off** (wide beams not drawn: a scratch stand-in for the old look), **wide** (main), **cost** (main + `docs/vfx/pending/beam-width-cost/`), **carry** (cost + `docs/vfx/pending/carryon-look/`). The plan: `beam-width-cost-plan-2026-12-01.md`.

## Answer

**VFX's cut saves 1.5 ms on the heaviest flight frame and still misses the budget: +2.16 ms against 1.0.** What the cut already draws at Medium would read +1.04 ms if High drew it too, which is at the line, not under it.

Added to the average frame over the old width. Built-in graphics, 1280x720, web, Reduce flashing on.

| Level | Flight: main | Flight: with the cut | Struggle: main | Struggle: with the cut |
| :-- | --: | --: | --: | --: |
| High | +3.66 | **+2.16** | +0.78 | +0.75 |
| Medium | +3.66 | **+1.04** | +0.78 | +0.40 |
| Low | +3.67 | **-0.64** | +0.65 | -0.11 |

- **The budget** (Look Profile spec, section 6): at most 1.0 ms added at the middle and 1.5 ms at the slow end. It also has to hold any aura or blast, and none is on screen here.
- **The reference holds:** main against off reads +3.66, the first reading's +3.76.
- **The struggle is inside the budget** in every arm. At High the cut saves nothing there.
- **The stream** (the trial's second switch) reads like the straight beam: flight +3.83 main, +2.35 with the cut; struggle +0.80 and +0.76 (High, one round).
- **Card:** the whole frame is about 2.0 ms in every arm.
- **The slow end (95th percentile):** struggle +0.3 to +0.7 at High, inside 1.5. Not readable for the flight frame (typical frame too near 16.7 ms with sync off; `beam-width-2026-12-01.md`).
- **The old-width flight frame already costs 18.3 ms** on this chip, over a 60 Hz frame before any widening.
- **The game would not drop its quality by itself here:** it steps down only below 42 frames a second for 2 s (`render/vfx/vfx_hub.gd`), and these frames are 18 to 22 ms. (Judged from frozen frames, not from play.)

## Where the cost sits (flight, High)

The beam's three layers, each priced by leaving it out of the picture. They add up to the whole.

| Layer | Main | With the cut |
| :-- | --: | --: |
| Glow (the faint outer sheath) | 1.46 ms | 0.89 ms |
| Body (the see-through width and its rim) | 2.63 ms | 1.85 ms |
| Core | 1.59 ms | 1.47 ms |
| **The beam altogether** | **5.68 ms** | **4.19 ms** |

For comparison the old-width beam is about 2.0 ms (off minus the beam hidden).

## The cut I propose (to VFX and Rendering, through the EP)

1. **At High, give a wide beam of the trial what the cut gives it at Medium.** Measured: +2.16 → +1.04 ms (saves 1.12; two rounds, 1.03 and 1.06). It is already built in VFX's park.
   - **Look price** (VFX's words and the saved frames): the ring texture inside the body goes; the filaments and the glow fringe's turbulence go; the core keeps its pattern.
   - Everything else the game does at Medium costs nothing in this scene (off reads 18.26 at both levels), so the 1.12 ms is the beam's.
2. **Then, to get under 1.0 with room:** VFX's first "if it still misses" step, no glow under the body. **Not timed.** The whole glow layer is 0.89 ms at High, so this saves less than that.

**Why not the glow step first**, which my plan would have allowed: 1.16 ms is needed, and the whole glow layer is 0.89. It cannot do it alone. "Three layers as one" is untimed and a bigger change; keep it for later.

ADR 0010 applies: the look is VFX's and Orb's to judge, and a number does not justify a worse one. **Not agreed with VFX or Rendering yet.**

## Second slot, the same day: step 2 and the carry-on

VFX built both steps I proposed (`docs/vfx/pending/beam-width-cost2/`). Read in one session on eed10810, built-in graphics, High; 18 of 18 runs valid. **Step 2's figure is provisional:** Rendering has asked for a fix to it (the body's rounded ends leave a thin crescent unglowed; one more uniform, no extra pass) before its look gate. Records: `runs/eed10810/beam-width-step2/`.

Added over the old width, mean:

| Arm | Flight (two rounds) | Struggle (one) |
| :-- | --: | --: |
| First cut | +2.18 ms | +0.75 ms |
| + step 1 (a wide beam takes Medium's detail at most) | +1.00 ms | +0.41 ms |
| **+ steps 1 and 2** (the glow drawn only past the edge) | **+0.46 ms** | +0.24 ms |

- **With both steps the beam is inside the 1.0 ms budget.** Step 1 alone sits on the line; step 2 saves 0.54 ms. Medians agree (flight +0.55).
- **The slow end:** struggle -0.1 ms, inside 1.5. Flight not readable (the old-width arm's 95th is the sync-off pairing).
- The 1.0 also has to hold any aura or blast. None is on screen here.

### Step 2 re-read with Rendering's crescent fix (third slot; this replaces the provisional figure)

VFX's `apply.patch` 37f0affb on the same base; 12 of 12 runs valid. VFX re-cut it once more afterwards (fd2402f2, a colour-only fix to the second fighter's pattern cells, no cost change expected); **these builds have 37f0affb**. Records: `runs/eed10810/beam-width-step2-fix/`.

| Arm | Flight (two rounds) | Before the fix | Struggle (one) |
| :-- | --: | --: | --: |
| First cut | +2.18 ms | +2.18 | +0.76 ms |
| + step 1 | +1.16 ms | +1.00 | +0.42 ms |
| **+ steps 1 and 2** | **+0.61 ms** | +0.46 | +0.27 ms |

- **Still inside the 1.0 ms budget** with both steps. Step 1 alone is now over it.
- **The fixed patch costs about 0.15 ms more than the first cut of it**, in both arms. The old-width and first-cut arms read the same as in the second slot (18.26 and 20.45 ms), so it is not the PC drifting. Step 2's own saving is unchanged (0.55 ms).
- Medians agree (flight +0.7 with both). The struggle's 95th is +0.6, inside 1.5; flight not readable.

**The carry-on costs +0.13 ms** on the built-in graphics (two rounds, +0.11 and +0.15; one card round +0.27 on a 3 ms frame). Read on the first cut, with VFX's staging (the second fighter on the ground, frozen 6 ticks after the carry-on starts); the frames differ and the carry arm draws 6 more meshes (3 in each pane). Not read together with steps 1 and 2.

### Step 2 on VFX's final patch (fourth slot)

VFX moved the crescent discard into `beam_glow.gdshader` only (`apply.patch` 93eb5b4e), to try to win back the 0.15 ms. Read on 7ac72811; 12 of 12 runs valid. Records: `runs/7ac72811/beam-step2-final/`, table `runs/7ac72811/beam-table.txt`.

| Arm | Flight (two rounds) | Third slot (37f0affb) | Struggle (one) |
| :-- | --: | --: | --: |
| First cut | +2.17 ms | +2.18 | +0.74 ms |
| + step 1 | +1.14 ms | +1.16 | +0.42 ms |
| **+ steps 1 and 2** | **+0.59 ms** | +0.61 | +0.27 ms |

- **It did not win back the 0.15 ms.** Every arm reads within 0.02 ms of the third slot.
- Still inside the 1.0 ms budget with no aura. With one, see `beam-combined-2026-12-02.md`: over in the flight frame.

## Not read

- **The carry-on's cost** (in the first slot; read in the second, above). My staging missed it: the level shot at 0.7 s shows no carry-on, and the cost and carry frames are identical byte for byte (draws 330 and 336; time +0.00 ms). VFX's notes say a level shot whose front stops off screen looks the same. It needs a staging where the carry-on is on screen, from VFX, and a short second slot. It is not "free".
- 1080p, the Windows program, normal flashing, a second PC, auras or blasts in the same frame.
- The register's A-PERF-05 is the frame spikes felt since 2026-11-01. This reading is the beam only.

## How it was read

- A frozen frame drawn 360 times with sync off; every arm froze the same sim state (`runs/eed10810/beam-width-cost/scene-check-*.txt`).
- **66 of 66 runs valid:** load 11% at most, no Godot process, no other capture browser. Browsers at below-normal priority.
- The batch stopped once after 26 runs because my runner's wait limit counted from the start of the batch; fixed, and resumed with no run repeated.
- The table: `runs/eed10810/beam-width-cost/table.txt`; every run: `runs.txt`. Saved frames show the fighters and stay in scratch.
- In the struggle frames the beams now start at the fighters (the first reading's frames had them a little above).
