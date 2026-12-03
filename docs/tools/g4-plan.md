# G4: the way to a passing reading on a candidate

Tools, 2026-12-02 (A2 job 3). **Status: first cut, updated 2026-12-03 for Legal's RL-358** (a locked candidate is read in the locked mode alone). The causes below are from readings taken before window 4. The readings on the new main (913f3587) are running; their column fills as they finish.

## Where it stands

| | |
| :--- | :--- |
| G4 | red |
| Pass line (Legal, RL-318) | primary at most 2.5; the 15%-lower count and the two-second memory at most 3 each; no red |
| What G4 needs | for a candidate with Reduce flashing **locked** (the friends' package is): the release reading of its **42 reduced clips**, plus the release rule's extra seeds and second captures, plus the pattern read (RL-328). An unlocked build needs both modes (84 clips) |
| Read in this pass | 14 of the baseline's 22 reduced clips, on 704a169f (**all before window 4**): 3 pass, 11 are over |
| Not read in this pass | plumevolc, transform, ring (four names), clash-night (over in the baseline); signature, clash, collapse, ring (three names) (passed in the baseline) |
| Never read in this pass | 20 more of the 42 required clips, outside the baseline's 22: mash, mashcity, signaturecity, clashcity, launchai, plumedesert, mashdummy (2), blastdummy (2), AI seeds 4, 43, 98, PR-4, 49, 8, 13, 15, 29, 88 |
| Normal mode | not needed for a locked candidate (RL-358) |

**No fix aimed at these counts has landed since the baseline** (e8a6cd2c, on 81c44e52). Camera's three reduced-mode parks are still parked. The clips that moved did so because golden window 2 made them different fights. ai-104, ai-39 and ai-106 now pass for that reason, not because a cause was removed, and they can come back.

## The causes

Every over-limit stretch of the 11 clips was listed from all four readings and looked at in stills (28 stretches). The kinds are judged from stills; none is proven by switching its cause off yet.

| Code | Cause | Owner | Stretches |
| :--- | :--- | :--- | :--- |
| F | The camera following or panning after a **fast fighter, mostly flying free** (not launched) in a split pane, with the split's opening, across lit windows, pale towers or banded ground | Camera (the motion), Rendering (the contrast) | 16 |
| S | The picture stepping back and forth during a melee, over lit windows or crater bands; looks like shake | Camera | 4 |
| D | The split or the cut-in panel opening, closing or swinging, mostly with a beam | Camera (VFX for the beam) | 5 |
| Z | A slow zoom and pan over a ruined city while a building falls | Camera, Rendering | 2 |
| L | The beam clash's rings and blooms pulsing | VFX | 1 |

- **27 of the 28 are camera-driven** in whole or in part. Only ai-PROTAGONIST-100 is not.
- **Buildings are the common surface:** about 20 of the 28 are over buildings (lit windows at night, pale towers). Most of the rest are over crater bands.

## Clip by clip

Counts are primary / 15% lower / 2 s memory. Ticks are 60 a second. Windows with several kinds list them all.

| Clip (all `-reduced`) | Baseline 81c44e52 | 704a169f | 913f3587 (after window 4) | Over-limit stretches on 704a169f (kind) | Owner of the first fix |
| :--- | :--- | :--- | :--- | :--- | :--- |
| rushcity | 4/4/3.5 | 4/4/4 | 4/4/3 | 311-490 F; 574-609 F; 804-885 F; 977-1077 F and D (the divider swings); 1243-1301 F | Camera |
| ai-9 | 4/4/3 | 4.5/4.5/3.5 | 4.5/4.5/4 | 156-225 S; 602-715 F; 804-826 F; 1254-1304 D and F; 3041-3230 F (bright slope) | Camera |
| ai-PROTAGONIST-100 | 5/5/4 | 4.5/4.5/3.5 | no beam clash now (VFX); clip not yet read | 3119-3303 L | VFX |
| ai-PROTAGONIST-74 | 3/4.5/3 | 3.5/3.5/1.5 | not yet | 1427-1511 F; 1560-1609 F | Camera |
| ai-RIVAL-107 | 4.5/4.5/4 | 3.5/4.5/2 | not yet | 3540-3597 F | Camera |
| signaturedummy RIVAL | 3.5/3.5/3.5 | 3/4/3 | 3/4/2 | 1133-1190 D and F; 2642-2685 S, then F; 3570-3633 D; 3691-3749 F (crater bands) | Camera |
| ai-RIVAL-36 | 3.5/4/3 | 3/4/2.5 | not yet | 91-179 D and F (beam struggle); 1524-1552 S | Camera |
| signaturedummy PROTAGONIST | 3/3.5/3 | 3/3.5/2.5 | not yet | 2642-2685 S, then F; 3556-3635 D | Camera |
| ai-7 | 3.5/3.5/2.5 | 3/3/3 | not yet | 728-781 F; 907-948 F | Camera |
| ai-RIVAL-100 | 3/3.5/3 | 3/3/3 | not yet | 3103-3124 F; 3184-3211 F | Camera |
| plumeice | 3/3/1 | 3/3/1.5 | not yet | 798-844 Z; 947-1003 Z | Camera |
| ai-104 | 4.5/4.5/3.5 | 2/2.5/2 PASS | not yet | none | |
| ai-39 | 5/5/3 | 2/2/1.5 PASS | not yet | none | |
| ai-106 | 3/3/2 | 2.5/3/1.5 PASS | not yet | none | |
| plumevolc | 3/3/2 | not read | not yet | | |
| transform | 3/3/1.5 | not read | not yet | | |
| ring, four names | 2.5/3/2, red 0.5 | not read | not yet | | |
| clash-night | 3/3/2 | not read | not yet | | |

Three clips are over only by a primary of 3 (ai-7, ai-RIVAL-100, plumeice): one change in a second too many. Each stretch is counted once below, by its main cause.

**The nightly's rushcity value is not the clip's.** Window 4 moved the match, and the two rushcity windows were re-pinned (71e46521) to ticks 285 to 524. The nightly captures at 960x540 only, so it will read about 3 there, not the 4.5 and over of before. That comes from the picture size and a moved match; **it is not a fix**. The full read on 913f3587 is still over: primary 4 and 15% lower 4 in both modes, at 1024x768 (ticks 641 to 699).

## Normal mode: not needed for a locked candidate

G4's own words say both modes. **Legal's RL-358** (`docs/legal/flash-normal-mode-ruling.md`, 2026-12-03) settles it: normal mode passes outright or not at all (no warning route), and a build that ships with Reduce flashing **locked** is read in that mode alone. The friends' package and the site builds already lock it. So the counting reading for this candidate is the **42 reduced clips**. An unlocked build, or offering full effects to anyone else later, brings the normal half back, and the camera fixes below do nothing for it.

The release check is changed to match (parked: `docs/tools/pending/locked-record/`): a one-mode record counts only when the build's own data says locked, it is a build of that commit, and no route back to normal mode is found.

Normal-mode readings taken, kept for later. **None is needed for a locked candidate.**

| Clip | Build | Reading | From | For a locked candidate |
| :--- | :--- | :--- | :--- | :--- |
| ai-PROTAGONIST-100-normal, the beam clash (ticks 3001-3360) | 704a169f | FAIL 4/5/4 at 960x540, 3.5/4/4 at 1024x768 | VFX | not needed for a locked candidate |
| rushcity-normal, full clip | 913f3587 | 4/4/3, over | Tools | not needed for a locked candidate |

## Fixes, by cause

A fix must keep Orb's rules: no dissolves, fades, slow wipes, full-screen blur or markers over the fighters; a visible change goes through the look gate.

| Kind | Fix | State on 11400c1c | Expected | Needs Orb |
| :--- | :--- | :--- | :--- | :--- |
| S | `reduced-no-shake` (Camera): no camera shake under Reduce flashing | parked; the code applies; its Tools grant needs a re-cut (mine) | removes what shake causes in S windows; not yet read | yes: a feel question ("power has weight") |
| F | `reduced-pan-cap` (Camera): the pane eases at a capped rate behind a **launched** body | parked; re-cut on b22dfc09 (ebbfcb1b) | **changes none of the F windows**: they are mostly free flight (Camera, `docs/camera/launched-follow-calm.md`) | not for this |
| F | `launch-hold-reduced` (Camera): a fast **launch** holds the frame wide, then catches up | parked; applies | reaches launches only, so not most F windows | only if it is still wanted |
| F, Z | Window grids and pale towers held closer to their facades under Reduce flashing (Rendering) | **tried and not a lever** (Rendering, d346c3e9, `docs/rendering/runs/913f3587/calm-windows-trial.txt`); stays off | on 913f3587: ai-9 602-715 went 3 to 4; ai-7 728-781 3 to 2; ai-RIVAL-100 3103-3211 3 to 2.5; rushcity 311-490 2/3 to 2/2. Windows are only 25 to 45% of what changes; the camera motion is the main cause | no longer asked |
| F | **Option 0** (Camera's paper): the cap's trigger widened to any fast split pane | not built; small | reaches the 120 to 164 fast ticks in each F window it traced; a fast flyer leads the pane by up to 0.08 of the width; not read | look gate |
| F | Options 1 and 2 (Camera's paper): sky-side framing, level follow | not built; small | less building in the pane at the same follow speed; not read | look gate |
| F | calm-tones arm A, mountainside bands (Rendering) | parked | signature went 3.5 to 3 when tried; helps no city clip | look gate |
| D | Under Reduce flashing: hold the divider's angle steady, and don't open and close the split or the cut-in again within a second (Camera) | not built | the changes these make go; not measured | look gate |
| L | `clash-steady` (VFX): the clash rings held steady under Reduce flashing | **ready, held** (8898c569; the EP's look gate passed). It lands only if the counting reading finds a clash stretch over the line | on today's code ai-PROTAGONIST-100 has no beam clash at all; VFX read seed 74 ticks 2651-3070 and seed 4 ticks 2861-3280 instead: 1/1/1 before and after | passed the look gate |
| F | The pale dusk ground (World) | not proposed yet | last resort: every dusk city changes | yes |

**What this adds up to:** no set of parked fixes is known to pass. S, D and L look fixable. F is 16 of 28 stretches, and **neither parked camera lever reaches most of it** (Camera, 2026-12-02): the nearest is option 0, not built. Calmer windows were tried and did not do it (Rendering, d346c3e9).

## Camera's calmer layout, read in full

`reduced-layout-calm` (e9100ace + grant da240591, switch on), Reduce flashing, on the 913f3587 code, full clips, both sizes. For kind D (the divider and the cut-in).

| Clip | main 913f3587 | with it | |
| :--- | :--- | :--- | :--- |
| signaturedummy RIVAL | 3/4/2, over | **2.5/3/3 PASS** | the first clip a camera change turns to pass |
| ai-RIVAL-36 | 3/4/3, over | 3/3/3, over | one stretch left, 1735-1790 |
| rushcity | 4/4/3, over | 4/4/3.5, over | no gain: its stretches are free flight (F) |
| ai-9 | 4.5/4.5/4, over | 4.5/4.5/4, over | no gain: F and S |

It is worth landing for D (look gate permitting). It does nothing for F.

## F: what's left

2026-12-03. Text and stills only. Limits: primary 2.5, the other two 3.

**1. Which clips, and how far over** (worst of the four readings; newest read of each)

| Clip | Code | F stretches | Worst there | Over by |
| :--- | :--- | :--- | :--- | :--- |
| ai-9 | 913f3587 | 602-715, 804-826, 3042-3071, 3120-3176, 3394-3446, 3548-3582 | 4.5/4.5/4 | 2 |
| ai-RIVAL-107 | 913f3587 | 3540-3597 | 4.5/4.5 | 2 |
| rushcity | 913f3587 | 405-452, 641-699, 900-1001 | 4/4 | 1.5 |
| ai-PROTAGONIST-74 | 704a169f | 1427-1511, 1560-1609 | 3.5/3.5 | 1 |
| ai-7 | 913f3587 | 728-781, 907-948 | 3 | 0.5 |
| ai-RIVAL-36 | 913f3587 | 1735-1790 | 3 | 0.5 |
| ai-RIVAL-100 | 704a169f | 3103-3124, 3184-3211 | 3 | 0.5 |
| plumeice (slow zoom, kind Z) | 704a169f | 798-844, 947-1003 | 3 | 0.5 |

The two signaturedummy clips have no F stretch left on 913f3587. **Unknown:** 4 clips that failed in the baseline are not yet read on this code, and 20 of the 42 have never been read.

**2. What changes in the picture.** The analyser records ticks and pixel counts, **not where**; this is from stills.

| What sweeps | Seen in |
| :--- | :--- |
| **Broad light and dark bands of dusk ground**, with little else in frame | rushcity 641-699 and 900-1001 (its two worst) |
| Building faces, roofs, window grids | ai-9 602-715 and 3394-3446; ai-7 both; ai-RIVAL-100 |
| A hill or slope edge against the dark sky | ai-RIVAL-107 3540-3597; ai-RIVAL-36 1735-1790 (with houses); ai-9's bright slope |
| Cliff and crater bands | ai-9 3394-3446 |

Windows are only 25 to 45% of what changes in a city pan (Rendering). Not looked at on this code: rushcity 405-452 and four of ai-9's. ai-RIVAL-36 693-728 is blast rings, not F.

**3. Levers left**

| Lever | Owner | Reaches | Look cost | State |
| :--- | :--- | :--- | :--- | :--- |
| Calmer ground bands under Reduce flashing, always on (not tied to speed) | World, Rendering | rushcity's two worst; slopes, craters | flatter dusk land in the default look | not built, not tried |
| Less contrast between hill edges and the sky | Rendering, Art | the sky-edge rows | a duller dusk skyline | not built |
| Calmer facades and windows | Rendering | city rows | washed-out pale towers | tried: helped 3 of 4, cleared too little |
| Camera speed | Camera | | a fighter drifts to the pane's edge | used up: the pair test clears nothing at both sizes |
| A method question: our rule counts each pixel's change as the whole scene scrolls past. Is that what the standard means for smooth one-way motion (which the pattern read exempts for stripes)? Worth a reading by a recognised analyser (ours is not one) on one F window? | Legal | all of F, either way | none | not asked |

A contrast drop that switches on with speed is not offered: it is a fade, which Orb rejects, and the change itself would count.

**Legal's answer (RL-373):** the standard is silent on scrolling, so the work is on the scenery; no change to the analyser, a limit or a gate. Rendering leads the ground-band trial with World.

**Motion set-aside on rushcity's two worst stretches** (`analyse-frames.js --set-aside`, 1024x768, 913f3587; RL-327, counts for no gate): **it sets aside 0% in both**, and the counts do not change (4/4/2 at 641-699, 3.5/3.5/2.5 at 900-1001, windows run alone). Why the changed pixels stay counted:

| Reason | 641-699, by window / by frame | 900-1001, by window / by frame |
| :--- | :--- | :--- |
| layers moving against each other | 47% / 90% | 56% / 88% |
| no match for the motion | 27% / 0% | 19% / 0% |
| a step of a quarter of the repeat or more | 20% / 0% | 20% / 0% |
| reversal | 6% / 10% | 6% / 12% |

So these are not what the set-aside calls smooth one-direction motion. Both stretches are in a split screen, which may be why "layers" leads; that was not tested.

**4. Recommendation and rough schedule**

1. **Ask Legal the method question now.** It costs nothing and may change what F needs. Don't wait for it, and don't change the analyser to get a pass.
2. **One trial in parallel:** calmer ground bands and skyline under Reduce flashing (World with Rendering). Read it on rushcity 641-699 and 900-1001 and ai-RIVAL-107 3540-3597 (minutes each), then Orb's look.
3. Land what already helps the other kinds (`reduced-layout-calm`; the shake lever if Orb says yes).
4. If the trial clears its windows, extend it to facades, then read the F clips in full (about 4 to 6 hours).

Roughly: 2 days to the trial's first readings, 2 to 3 more for a second pass and full clips, then 2 to 3 nights for the counting reading (the 42 clips, 22 extra seeds and second captures, about 25 hours). **About a week at best, and F may not clear**: then Orb chooses between a visibly calmer dusk world under Reduce flashing and a later date.

## Order of work

1. **Tools, running now:** on 913f3587, the 10 camera-driven clips, then the 8 not read. About 5 to 6 hours of capture, one at a time.
2. **Tools, next, about 20 minutes:** `reduced-no-shake` on the S windows (ai-9 156-225, ai-RIVAL-36 1524-1552, signaturedummy PROTAGONIST 2642-2685), on builds of 704a169f. The pan cap and the launch hold are no longer read on F windows: they don't act there.
3. **Camera, VFX, Rendering:** the briefs below. Each fix is read first on its own windows, then on its clips in full.
4. **Orb's question** (shake), with a picture, as soon as step 2 has numbers.
5. **Settle the picture:** Camera's window and split-sooner (split timing is a number in code), and which trial switches the candidate carries. The counting reading must be of the candidate's packed data.
6. **The counting reading:** the 42 reduced clips. At today's speed (18 minutes a full clip on average) that is about 13 hours of capture, one at a time. The release rule adds to it: 22 further AI seeds, a second capture of every clip whose worst second is above 2.0, and a re-capture of sensitive clips. This still needs nights and a PC that is otherwise quiet.
7. **The pattern read (RL-328):** stills with motion direction from the candidate, in the locked mode, to Legal.
8. **G21:** the reading of the Windows and Linux programs themselves, after the package exists.

## What Tools can run now without anyone

- Steps 1 and 2.
- A re-cut of the `reduced-no-shake` grant, and of the pan cap's once Camera re-cuts the code.
- A park of the stretch lister as `tools/flash/`, so owners can list their own windows after a fix.

## Briefs I would send

**Camera**
1. Build option 0 and try options 1 and 2, with a reading on the F windows. (The pan cap is re-cut.)
2. Under Reduce flashing, stop the divider swinging and the split or cut-in opening and closing within a second. Windows: rushcity 977-1077, signaturedummy RIVAL 1133-1190 and 3570-3633, ai-RIVAL-36 91-179, ai-9 1254-1304.
3. Say whether ai-9 156-225 is shake or the follow jittering.
4. The paper is done (`docs/camera/launched-follow-calm.md`).

**VFX**
1. ai-PROTAGONIST-100 3119-3303: the beam clash rings under Reduce flashing, as in the table.

**Rendering:** the calmer-windows trial is done (not a lever). No further ask until the camera fixes are read.

**Orb, through the EP, one at a time**
1. Is no camera shake acceptable in the default look?

The launch question (follow close, or hold wide) is set aside: most F stretches are not launches.

(The third question, a dimmer night city, is dropped with the trial.)

## How this was read

- Same clips, page words (`?flashcap=1&planet=7&meteor=loud&tiles=1`), sizes (960x540 and 1024x768) and scales as the baseline; each clip in full; one capture at a time, below normal priority.
- All 14 ran on 704a169f, before window 4. Readings stopped twice for Performance's quiet windows; the one clip cut off was read again in full.
- The stretch counts are windows over the pass line in any of the four readings. The stills are kept outside the repository: they show the fighters.
- Not proven: the kinds (from stills); that headless runs agree; that one capture of a clip is enough (the release check's margin rules ask for more on borderline clips).
