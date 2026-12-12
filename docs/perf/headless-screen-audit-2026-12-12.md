# Older headless records and the 64 by 64 screen (2026-12-12)

Performance and Platform, for the EP. Reading only: nothing was run. A headless Godot keeps a 64 by 64 window unless a script sets one (`tools/scratch-hooks/hook-stages.mjs` and `tools/crater-floor/hook-count.mjs` already did, through `--vpw`). This lists what anyone still relies on and whether the screen touches it. I judged each record from its method and result lines, not a full re-read.

**Nothing needs re-running beyond the quiet-window Pile-On set already planned.**

## The frame budget page (`budgets.md`)

| Row or figure | How it was read | Touched by the screen? |
| :--- | :--- | :--- |
| Frame time, draw calls, primitives, memory, first load, start to first frame | web build in Chrome, 1280 by 720 (`audit-2026-10-16.md`) | No. Stands |
| Sim tick (0.31 ms native) | native headless, `native-cpu-bench.ps1` | No: the screen does not enter the sim. Stands |
| View update (1.89 ms mean, p99 5.2 native); FX and camera (0.48, p99 0.96 native) | the same, **64 by 64** | **Yes.** Use the web figures beside them (2.0 to 2.4; 0.57 to 0.81), read at 1280 by 720 |

`native-cpu-bench.ps1` sets no size, so its view column should not be used again until it does. Its tick column is sound.

## Boot time

| Record | Conclusion still used | Touched? |
| :--- | :--- | :--- |
| `boot-split.md` (headless) | about half the launch is script compile before the first frame (about 9 s through `boot_entry`) | No: script loading does not depend on the window. The "view and tile ground built" share (3.7 s) might, and nothing rests on it |
| `quiet-window-2026-12-07.md`, Loading (headless) | 11 to 15 s to the menu | Possibly, a little; the record already says it is not what a player waits for. Orb's one-click run answers it, not another headless run |
| `desktop-boot-2026-10-27.md`; budgets' 20 to 26 s | windowed desktop launches and the web build | No (not headless at 64 by 64) |

## Minimum specs' inputs (ADR 0013)

The ADR holds no measurements. What would feed it:

| Record | Figure | Touched? |
| :--- | :--- | :--- |
| `oldpc-result-2026-11-01.md`, headless half | GTX 1080 PC sim tick 0.67 ms mean, 2.2 times this PC; same hashes | No: sim only |
| the same, browser half | frame figures in a real 925 by 846 window | Not headless. Note it is a smaller window than 1280 by 720 |
| `hitch-table-2026-10-31.md` (headless) | sim ticks over 16 ms, by cause | No: sim steps |
| `quiet-window-2026-12-07.md`, horde line (headless) | sim tick mean and p99 | No |
| Deck bench | not yet run with a drawn screen | nothing to correct |

## Others

- **Press-to-draw latency** (`quiet-window-2026-12-07.md`, headless): a strike on the plain build reads 43 to 46 ms of a 50 ms line, before drawing. It is mostly ticks and frame scheduling; each frame's own work was done at 64 by 64. Worth re-reading only if strike latency comes up again.
- **Pile-On timings** of `fdc0ed4dc` (including the shell-scan sizing), `e3e708949` and `c404cde05`: view-side figures are at 64 by 64. The quiet set at 1280 by 720 replaces them; the shell-scan fix removes work and needs no new sizing.
- **Web-build records** (the beam, aura, look and latency reads at 1280 by 720) and the crater-floor and stage-timer runs (they set the size) are not affected.
- **Audio warm-up records** (headless): sound build times; the screen does not enter.
