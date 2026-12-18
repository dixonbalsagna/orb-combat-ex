# The in-wave tips, re-read as they would ship (Rendering, 18 December 2026)

**Verdict: PASS.** All 8 flash reads pass. Tips raise the readings by at most a step (worst 2, against 1.5 without them). The eased start reads as a turn, not a lurch: about 0.4 px on the first frame where it was 19, rising over 7 frames. Each building tip now turns once the knocked body has landed, so the turn follows the body into the building rather than jumping on the hit.

**The catch is how often tips come.** This seed took 2 tips in 200 s, both in the first 12 s, and none after: 0.6 a minute. Encounter's 8 seeds averaged about 1 a minute.

This is the EP's brief of 18 December, and it follows the first read in [runs/ccd57f9d/lens-tips](../../ccd57f9d/lens-tips/README.md), where 16 of 18 tips were fallback pushes starting at full speed.

## The builds

Both are scratch trees in Orb's state (`tools/orb-state.mjs`), exported for the web.

| | Build | Orb's state |
| :--- | :--- | :--- |
| **Before** | 670a3fc52, Orb's copy as it stands: tips off, lens off | 32 keys of 29 rows, 0 wrong |
| **After** | 670a3fc52 + `building-tip-wait.patch` + the tips trial row (`grant-tools-pile-on-tips.patch`, `grant-netcode-pile-on-tips.patch`) | 33 keys of 30 rows, 0 wrong |

- The after build's director files (`swing.gd`, `horde.gd`, `horde_check.gd`) are byte-identical to main at 4f60597c8, where building-tip-wait has since landed (269c5cab2). So the after build is today's main plus the trial row.
- Its data: tips on, lens off, `tip.fallback` "none", `tip.easeTicks` 8, `tip.sightD` 6,000.
- Both imported with 0 SCRIPT ERROR.
- Each has the read-only probe of the first read ([swfeed-probe.diff](../../ccd57f9d/lens-tips/swfeed-probe.diff)), which records the swing's feed lines and the drawn heading's change every tick.

## How often tips show

The probe ran pileon1, seed 12345, from the first tick for 12,000 ticks (200 s), on the after build.

- **Tips taken: 2.** Both aimed at a building, and both waited for the knocked body to land:

  | The blow | The landing and the turn | Turn |
  | :--- | :--- | :--- |
  | tick 63 | tick 130 | +8° |
  | tick 668 | tick 691 | -8° |

- **Not taken: 55.**
  - 52 times there was "no place to tip toward". With the fallback off and the cap at 6,000, a town is in reach only in a band about 560 units wide.
  - 2 came while a building tip waited for its body, and nothing turns under the flight.
  - 1 was refused for the 3 s gap.
- **The rate is 0.6 a minute on this seed, and all of it in the first 12 s.** For 188 s after that, nothing qualified.
- Encounter measured 55 tips in 8 seeds of about 6.5 minutes, about 1 a minute (4 to 13 a run).
- This seed's course made a net turn of 100° in 200 s, all from the four rest swings (64°, 120°, 60° and 96°). The two tips cancel out.
- The first read's build turned 300° in 115 s.

## Does the eased start read as a turn, not a lurch?

**Yes.** Here is the turn per tick as drawn, measured from the tiles' own heading:

| Tip | Ticks | Degrees a tick, as drawn |
| :--- | :--- | :--- |
| 1 (130) | 132 to 147 | 0.018, 0.111, 0.262, 0.438, 0.612, 0.762, 0.871, 0.928, 0.928, 0.871 … 0.018: 8.00° in 16 ticks |
| 2 (691) | 693 to 708 | the same, the other way |

- This is exactly Encounter's planned curve. The first read's tip moved 0.959° on its first tick.
- At 1024 wide, 1° is about 20 px at the frame's edge, so the eased tip moves:
  - about 0.4 px on its first frame;
  - 2, 5 and 9 px on the next three;
  - about 18 px at its peak, for two frames.

  The old tip jumped 19 px on the hit.
- **No hold, lurch, hold.** The turn starts soft and settles soft. It is still quick, a quarter of a second for 8°, with the same top speed as before. So it reads as a brisk follow, not a glide.
- **The building wait helps it read.** The view now turns when the body strikes the building, so the turn has a visible cause, and it no longer lands on top of the blow's own shake and flash.
  - In the stills after tip 2, the knocked body breaks the near building with debris. In the first read, the turn came while the body was still in the air.
- **Outside the tips:** the four rest swings ease in and out at their usual 0.5° a tick, and nothing else turns.

## The side-by-side

The pictures are at 1024x768, normal mode:
- left: before;
- right: after;
- frame n is tick 40 + n.

They show fighters, so they stay in Rendering's scratch, never in the repository. The paths are in the report.

| Frame | Tick | What it shows |
| :--- | :--- | :--- |
| 23 | 63 | The blow at the building. The course doesn't turn: it waits. The two pictures are the same |
| 88 | 128 | Just before the landing. Still the same |
| 99 | 139 | Mid-turn: the after view is half-way through its 8° |
| 110 | 150 | After the turn. The near houses and the town on the hill have shifted left in the after view. The knocked body is at the tall house it was sent at, where the before view still has it in the air. **The pictures differ where the tip acts** |
| 400 | 440 | The fight between tips, on its turned course |
| 650, 660, 672 | 690, 700, 712 | Tip 2: before, mid-turn and after. The matches have parted by now, and the after view's body breaks the near building as the view turns back |

There's also `tips.gif` (the whole stretch, every 4th frame) and `close/tip1-close.gif` (tip 1 frame by frame, frames 84 to 116). For the old start, compare `docs/rendering/img/lens-tips/close/tip1-close.gif` from the first read (git-ignored, on this PC).

## Flash, both modes, both sizes

- The stretch: pileon1, seed 12345, ticks 41 to 760 (720 frames), both tips inside it.
- One capture at a time, all of them in the EP's quiet window (03:19 to 03:51), at 4.9 to 8.3 frames a second, so all are valid (RL-131).
- Each was read at scale 1 and 2. A cell gives general / area / 2 s memory at full scale, then at half; the verdict is the worse of the two.
- Red and dips were 0 in every capture.

| Size | Mode | After (tips on) | Before (Orb's copy) |
| :--- | :--- | :--- | :--- |
| 960x540 | reduced | PASS (1/1/1; half 1/1/2) | PASS (1/1/0.5; half 1/1/0.5) |
| 960x540 | normal | PASS (1/1/1; half 1/1/1.5) | PASS (1/1/0.5; half 1/1.5/1) |
| 1024x768 | reduced | PASS (1/1/1; half 1.5/1/1) | PASS (0.5/1.5/0.5; half 1/1.5/1) |
| 1024x768 | normal | PASS (1/1/1; half 1.5/1.5/1) | PASS (1/1.5/1; half 1/1/0.5) |

The worst after reading is 2, the 2 s memory at 960 reduced at half scale, against a line of 2.5. The two turns sit 9 s apart, so the 2 s memory sees each tip alone.

## Limits

- **One seed.** Its two tips both fell in the first 12 s, near the city where the wave starts. A seed with tips toward a town mid-wave wasn't found here. Encounter's runs have them.
- **What 18 px a frame looks like** on a TV at a sofa's distance hasn't been seen, only in captures.
- **The stretch is the match's first 13 s,** while the intro's entry ease is still settling. Both builds have the same intro, so the side-by-side compares like with like.
