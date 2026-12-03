# G4: the way to a passing reading on a candidate

Tools, 2026-12-02 (A2 job 3). **Status: first cut.** The causes below are from readings taken before window 4. The readings on the new main (913f3587) are running; the table gets their column when they finish.

## Where it stands

| | |
| :--- | :--- |
| G4 | red |
| Pass line (Legal, RL-318) | primary at most 2.5; the 15%-lower count and the two-second memory at most 3 each; no red |
| What G4 needs | the release reading of the candidate: 84 clips, 42 with Reduce flashing and 42 without; plus the pattern read (RL-328) |
| Read in this pass | 14 of the baseline's 22 reduced clips, on 704a169f (**all before window 4**): 3 pass, 11 are over |
| Not read in this pass | plumevolc, transform, ring (four names), clash-night (over in the baseline); signature, clash, collapse, ring (three names) (passed in the baseline) |
| Normal mode | not read in this pass |

**No fix aimed at these counts has landed since the baseline** (e8a6cd2c, on 81c44e52). Camera's three reduced-mode parks are still parked. The clips that moved did so because golden window 2 made them different fights. ai-104, ai-39 and ai-106 now pass for that reason, not because a cause was removed, and they can come back.

## The causes

Every over-limit stretch of the 11 clips was listed from all four readings and looked at in stills (28 stretches). The kinds are judged from stills; none is proven by switching its cause off yet.

| Code | Cause | Owner | Stretches |
| :--- | :--- | :--- | :--- |
| F | The camera following or panning after a launched or fast fighter, usually in a split pane, across lit windows, pale towers or banded ground | Camera (the motion), Rendering (the contrast) | 16 |
| S | The picture stepping back and forth during a melee, over lit windows or crater bands; looks like shake | Camera | 4 |
| D | The split or the cut-in panel opening, closing or swinging, mostly with a beam | Camera (VFX for the beam) | 5 |
| Z | A slow zoom and pan over a ruined city while a building falls | Camera, Rendering | 2 |
| L | The beam clash's rings and blooms pulsing | VFX | 1 |

- **27 of the 28 are camera-driven** in whole or in part. Only ai-PROTAGONIST-100 is not.
- **Buildings are the common surface:** about 20 of the 28 are over buildings (lit windows at night, pale towers). Most of the rest are over crater bands.

## Clip by clip

Counts are primary / 15% lower / 2 s memory. Ticks are 60 a second. Windows with several kinds list them all.

| Clip (all `-reduced`) | Baseline 81c44e52 | 704a169f | Over-limit stretches (kind) | Owner of the first fix |
| :--- | :--- | :--- | :--- | :--- |
| rushcity | 4/4/3.5 | 4/4/4 | 311-490 F; 574-609 F; 804-885 F; 977-1077 F and D (the divider swings); 1243-1301 F | Camera |
| ai-9 | 4/4/3 | 4.5/4.5/3.5 | 156-225 S; 602-715 F; 804-826 F; 1254-1304 D and F; 3041-3230 F (bright slope) | Camera |
| ai-PROTAGONIST-100 | 5/5/4 | 4.5/4.5/3.5 | 3119-3303 L | VFX |
| ai-PROTAGONIST-74 | 3/4.5/3 | 3.5/3.5/1.5 | 1427-1511 F; 1560-1609 F | Camera |
| ai-RIVAL-107 | 4.5/4.5/4 | 3.5/4.5/2 | 3540-3597 F | Camera |
| signaturedummy RIVAL | 3.5/3.5/3.5 | 3/4/3 | 1133-1190 D and F; 2642-2685 S, then F; 3570-3633 D; 3691-3749 F (crater bands) | Camera |
| ai-RIVAL-36 | 3.5/4/3 | 3/4/2.5 | 91-179 D and F (beam struggle); 1524-1552 S | Camera |
| signaturedummy PROTAGONIST | 3/3.5/3 | 3/3.5/2.5 | 2642-2685 S, then F; 3556-3635 D | Camera |
| ai-7 | 3.5/3.5/2.5 | 3/3/3 | 728-781 F; 907-948 F | Camera |
| ai-RIVAL-100 | 3/3.5/3 | 3/3/3 | 3103-3124 F; 3184-3211 F | Camera |
| plumeice | 3/3/1 | 3/3/1.5 | 798-844 Z; 947-1003 Z | Camera |
| ai-104 | 4.5/4.5/3.5 | 2/2.5/2 PASS | none | |
| ai-39 | 5/5/3 | 2/2/1.5 PASS | none | |
| ai-106 | 3/3/2 | 2.5/3/1.5 PASS | none | |
| plumevolc | 3/3/2 | not read | | |
| transform | 3/3/1.5 | not read | | |
| ring, four names | 2.5/3/2, red 0.5 | not read | | |
| clash-night | 3/3/2 | not read | | |

Three clips are over only by a primary of 3 (ai-7, ai-RIVAL-100, plumeice): one change in a second too many. Each stretch is counted once below, by its main cause.

**The nightly's rushcity value is not the clip's.** Window 4 moved the match, and the two rushcity windows were re-pinned (71e46521) to ticks 285 to 524. The nightly captures at 960x540 only, so it will read about 3 there, not the 4.5 and over of before. That comes from the picture size and a moved match; **it is not a fix**. The full read on 913f3587 is still over: primary 4 and 15% lower 4 in both modes, at 1024x768 (ticks 641 to 699).

## Normal mode counts for G4

**Yes.** G4 is the candidate read in **both modes** (`docs/legal/outside-tester-gates.md`), and the release record needs every clip captured with Reduce flashing off as well as on. Only G21, the desktop programs, is the locked reduced mode alone (RL-275). A fix that works only under Reduce flashing therefore closes nothing for the normal half; the parked camera fixes are all of that kind.

Normal-mode readings known so far (not a full set):

| Clip | Build | Reading | From | Note |
| :--- | :--- | :--- | :--- | :--- |
| ai-PROTAGONIST-100-normal, the beam clash (ticks 3001-3360) | 704a169f | **4/5/4** at 960x540 | VFX | the same before and after VFX's change |
| rushcity-normal, full clip | 913f3587 | **4/4/3**, over | Tools | the same counts as its reduced reading |

## Fixes, by cause

A fix must keep Orb's rules: no dissolves, fades, slow wipes, full-screen blur or markers over the fighters; a visible change goes through the look gate.

| Kind | Fix | State on 11400c1c | Expected | Needs Orb |
| :--- | :--- | :--- | :--- | :--- |
| S | `reduced-no-shake` (Camera): no camera shake under Reduce flashing | parked; the code applies; its Tools grant needs a re-cut (mine) | removes what shake causes in S windows; not yet read | yes: a feel question ("power has weight") |
| F | `reduced-pan-cap` (Camera): the pane eases at a capped rate behind a launched body | parked; **no longer applies** (window 4 changed `split_rig.gd`) | partial, by Camera's and Rendering's own estimate; not yet read | look gate |
| F | `launch-hold-reduced` (Camera): a fast launch holds the frame wide, then catches up | parked; applies | the largest cut in motion offered (on one clash, ticks over its speed line fell 93 to 20 and 57 to 1); pixels not read | yes: follow close, or hold wide then catch up |
| F, Z | Window grids and pale towers held closer to their facades under Reduce flashing (Rendering) | **tried and not a lever** (Rendering, d346c3e9, `docs/rendering/runs/913f3587/calm-windows-trial.txt`); stays off | on 913f3587: ai-9 602-715 went 3 to 4; ai-7 728-781 3 to 2; ai-RIVAL-100 3103-3211 3 to 2.5; rushcity 311-490 2/3 to 2/2. Windows are only 25 to 45% of what changes; the camera motion is the main cause | no longer asked |
| F | calm-tones arm A, mountainside bands (Rendering) | parked | signature went 3.5 to 3 when tried; helps no city clip | look gate |
| D | Under Reduce flashing: hold the divider's angle steady, and don't open and close the split or the cut-in again within a second (Camera) | not built | the changes these make go; not measured | look gate |
| L | The clash rings under Reduce flashing: one set that holds, not rings re-drawn bright and dark; keep their step against the night sky small (VFX) | not built | ai-PROTAGONIST-100's only stretch | look gate |
| F | The pale dusk ground (World) | not proposed yet | last resort: every dusk city changes | yes |

**What this adds up to:** no set of parked fixes is known to pass. S, D and L look fixable. F is 16 of 28 stretches and its offered fixes are partial or are Orb's taste. Calmer windows were tried and did not do it (Rendering, d346c3e9), so what is left for F is the camera's motion. If the lever readings show the pan cap is not enough, Orb has to decide on holding the frame.

## Order of work

1. **Tools, running now:** on 913f3587, the 10 camera-driven clips, then the 8 not read. About 5 to 6 hours of capture, one at a time.
2. **Tools, next, about an hour:** the three parked camera fixes, each alone, on the windows where they should bite (builds of 704a169f, made before window 4, so they compare with the table above):
   - no shake: ai-9 156-225, ai-RIVAL-36 1524-1552, signaturedummy PROTAGONIST 2642-2685;
   - pan cap: rushcity 574-885, ai-9 602-715 and 3041-3230;
   - launch hold: rushcity 311-490.
3. **Camera, VFX, Rendering:** the briefs below. Each fix is read first on its own windows, then on its clips in full.
4. **Orb's three questions**, with clip pairs, as soon as step 2 has numbers.
5. **Settle the picture:** Camera's window and split-sooner (split timing is a number in code), and which trial switches the candidate carries. The counting reading must be of the candidate's packed data.
6. **The counting reading:** 84 clips in both modes. At today's speed (18 minutes a full clip on average) that is about 25 hours of capture, one at a time. This needs a plan of its own: nights, and a PC that is otherwise quiet.
7. **The pattern read (RL-328):** stills with motion direction from the candidate, both modes, to Legal.
8. **G21:** the reading of the Windows and Linux programs themselves, after the package exists.

## What Tools can run now without anyone

- Steps 1 and 2.
- A re-cut of the `reduced-no-shake` grant, and of the pan cap's once Camera re-cuts the code.
- A park of the stretch lister as `tools/flash/`, so owners can list their own windows after a fix.

## Briefs I would send

**Camera**
1. Re-cut `reduced-pan-cap` on main.
2. Under Reduce flashing, stop the divider swinging and the split or cut-in opening and closing within a second. Windows: rushcity 977-1077, signaturedummy RIVAL 1133-1190 and 3570-3633, ai-RIVAL-36 91-179, ai-9 1254-1304.
3. Say whether ai-9 156-225 is shake or the follow jittering.
4. Paper: anything beyond the cap and the hold for the pane following a launched body (16 stretches).

**VFX**
1. ai-PROTAGONIST-100 3119-3303: the beam clash rings under Reduce flashing, as in the table.

**Rendering:** the calmer-windows trial is done (not a lever). No further ask until the camera fixes are read.

**Orb, through the EP, one at a time**
1. Is no camera shake acceptable in the default look?
2. On a fast launch, should the camera follow close, or hold wide and then catch up?

(The third question, a dimmer night city, is dropped with the trial.)

## How this was read

- Same clips, page words (`?flashcap=1&planet=7&meteor=loud&tiles=1`), sizes (960x540 and 1024x768) and scales as the baseline; each clip in full; one capture at a time, below normal priority.
- All 14 ran on 704a169f, before window 4. Readings stopped twice for Performance's quiet windows; the one clip cut off was read again in full.
- The stretch counts are windows over the pass line in any of the four readings. The stills are kept outside the repository: they show the fighters.
- Not proven: the kinds (from stills); that headless runs agree; that one capture of a clip is enough (the release check's margin rules ask for more on borderline clips).
