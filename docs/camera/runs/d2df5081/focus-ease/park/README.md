# focus-ease: a jump of the camera's aim is always eased (Camera, 2026-12-12)

**In plain words:** when you took a new target in a one-player Pile-On, the picture could jolt toward it instead of gliding. Now it starts and stops as gently as every other move.

Render and test only, all Camera's files, no grant. It acts only inside the `pileOnCalm` piece. **Apply it after `docs/camera/pending/windup-nod/`.**

## The fault

The calm camera does two things. It **eases** toward where the picture should be, with a limit on how fast it may speed up or slow down. And it **keeps pace** with the bodies it follows, so a flying player isn't left behind. The pace has no limit, and it was read from how far the aim moved, whatever moved it. So whenever the aim *jumped*, the jump was taken as pace, and the picture jolted after it.

It had three doors:
- a new focus enemy;
- the zoom coming in (the player's box shrinks with it);
- the move for a wind-up (gone with windup-nod).

**The rule now:** the pace is only what the kept bodies moved themselves that tick. Any jump goes to the eased approach, whatever caused it.

I first fixed only the focus change. The proof row then caught the zoom's jolt and an angled shot's, so the general rule replaced the narrow one.

## Measured as the wind-up was (Orb's state, the target on, one player)

20 runs of 60 s on the same matches, 8 of them in waves 5 to 8. A *hard start* is a change of speed past the camera's own top limit (10 screen-widths a second, each second).

| Focus changes | Before | After |
| :--- | ---: | ---: |
| How often the focus changes | 51 a minute (waves 1-2), 45 (waves 5-8) | same |
| ...and the aim jumps by over 1% of the width | 6.9, 3.8 | same |
| **Hard starts from one** | **1.75, 0.88 a minute** | **0.17, 0.25** |
| How far the aim jumps | median 3% of the width, 13% at most | same |
| A new focus that began out of the picture: ticks until it's in | median 2 | **median 3** (waves 5-8: 2 and 2) |
| ...not in within 0.75 s | 17 of 614, 13 of 356 | the same |
| Target in view | 98.9%, 99.0% | 98.8%, 98.9% |

- **What triggers them:** nearly all (952 of 970) are the player taking a target, usually in the moment of a lunge at it. Nothing suggests the fix is easy to feel by itself: the lunge moves the picture in the same moment.
- The few left after the fix aren't the jump. They are the player's own lunge, or the stop after one, in the same few ticks.
- These play figures were read with the narrow rule, beside an early form of the general one that gave the same two numbers (0.17 and 0.25). The final code's play figures come with the lunge read. The held-still rows below are the final code.

**With nothing else moving** (the new *refocus* row: the match held still, the player's target switched to each other enemy in turn):

| | Main's data | Orb's full state |
| :--- | ---: | ---: |
| switches past the limit, now | **0 of 7** | **0 of 19** |
| the old way put back | 7 of 7 | 16 of 19 (up to 18 times the limit) |

## The patch

| File | Change |
| :--- | :--- |
| `render/camera/split_rig.gd` | the goal's pace is held to what the kept bodies moved (`focus_ease`, `_poc_at`) |
| `render/camera/camera_params.gd` | `POC_FOCUS_EASE` true |
| `render/camera/tests/pile_calm_check.gd` | the refocus row; `--refocus` runs it alone, `--refocus-old` puts the old way back |
| `docs/camera/pile-on-camera.md` | a section on the rule |

## Proof (results.txt)

| | Main's data | Orb's full state |
| :--- | :--- | :--- |
| `pile_calm_check` | **43 passed** | **43 passed** |
| `target_frame_check` | 36 passed | 4 of 36 fail, **and the same 4 fail with main's unpatched camera** |
| `horde_view_read --calm`, 12 runs | (not run) | its seam rows fail, **and fail with main's unpatched camera too** (0 crossings read). One two-player run has an enemy out of the picture for 19 ticks against a limit of 15; the calm camera doesn't act with two players |
| the roof look (`--roof`, 11 runs) | - | **10 of 10** roof contacts seen, 9 on the tick |

**For the EP: `target_frame_check`'s four rows in Orb's state are stale, not a fault of either patch.** The check never says whether the calm camera is on, so with Orb's data it judges the calm one by rows written for the other (a target 14 to 16 body heights off must stay in the picture). The calm camera lets a target that far leave rather than draw the player smaller than the readable size; that was the stand-in's ask for fix 1. The rows need their own switch, as the idle row did.

**The look gate is still owed:** one side-by-side by Rendering for this and windup-nod.

## Apply

    git -c core.autocrlf=false apply docs/camera/pending/windup-nod/windup-nod.patch
    git -c core.autocrlf=false apply docs/camera/pending/focus-ease/focus-ease.patch
