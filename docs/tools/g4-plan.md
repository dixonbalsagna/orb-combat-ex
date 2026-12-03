# G4: the way to a passing reading on a candidate

Tools, 2026-12-03 (A2 job 3). Numbers are from full readings on main's game code as of 913f3587 (after window 4; nothing the player runs has changed since), Reduce flashing on, unless a row says otherwise.

## Where it stands

| | |
| :--- | :--- |
| G4 | red |
| Pass line (Legal, RL-318) | primary at most 2.5; the 15%-lower count and the two-second memory at most 3 each; no red |
| What G4 needs | for a candidate with Reduce flashing **locked** (the friends' package is): the release reading of its **42 reduced clips**, plus the release rule's extra seeds, second captures and sensitive re-captures, plus the pattern read (RL-328). An unlocked build needs both modes |
| Read on this code | 19 of the 42: **5 pass, 14 are over** (33 over-limit stretches) |
| Not read on this code | 23 of the 42 (running now): 20 never read, plus ai-104, ai-39 and ai-106, which passed on 704a169f |
| Normal mode | not needed for a locked candidate (RL-358) |

No fix aimed at these counts has landed since the baseline (e8a6cd2c, on 81c44e52). Clips that moved did so because later golden windows made them different fights.

## The causes

Kinds are judged from stills; none is proven by switching its cause off, except where a trial below says so.

| Code | Cause | Owner | Stretches |
| :--- | :--- | :--- | :--- |
| F | The camera following or panning after a **fast fighter, mostly flying free** (not launched), across lit windows, pale houses and towers, hill edges or banded ground; often in a split pane | Camera (the motion), Rendering (the contrast) | 21 |
| Z | A slow zoom and pan over craters or a ruined city | Camera, Rendering | 5 |
| S | The picture stepping back and forth during a melee; looks like shake | Camera | 3 |
| D | The split or the cut-in panel opening, closing or swinging, mostly with a beam | Camera (VFX for the beam) | 2 |
| L | A beam clash's blooms pulsing (by the stills; VFX to confirm) | VFX | 1 |
| R | Blast rings | VFX | 1 |

**31 of the 33 are camera-driven** in whole or in part.

## Clip by clip

Counts are primary / 15% lower / 2 s memory. Ticks are 60 a second.

| Clip (all `-reduced`) | Baseline 81c44e52 | 704a169f | **913f3587** | Over-limit stretches on 913f3587 (kind) |
| :--- | :--- | :--- | :--- | :--- |
| ai-9 | 4/4/3 | 4.5/4.5/3.5 | **4.5/4.5/4** | 156-225 S; 602-715 F; 804-826 F; 3042-3071 F; 3120-3176 F; 3394-3446 F; 3548-3582 F |
| ai-RIVAL-100 | 3/3.5/3 | 3/3/3 | **4.5/4.5/4** | 1005-1060 L; 2954-3044 F; 3187-3238 F; 3271-3353 F |
| ai-RIVAL-107 | 4.5/4.5/4 | 3.5/4.5/2 | **4.5/4.5/2** | 3540-3597 F |
| rushcity | 4/4/3.5 | 4/4/4 | **4/4/3** | 405-452 F; 641-699 F; 900-1001 F |
| transform | 3/3/1.5 | not read | **3.5/4/2** | 257-345 F, with the split opening |
| signaturedummy RIVAL | 3.5/3.5/3.5 | 3/4/3 | **3/4/2** | 1133-1188 D; 2642-2684 S then F |
| ai-RIVAL-36 | 3.5/4/3 | 3/4/2.5 | **3/4/3** | 91-179 D and F; 693-728 R; 1735-1790 F |
| signaturedummy PROTAGONIST | 3/3.5/3 | 3/3.5/2.5 | **2.5/4/2.5** | 2642-2684 S then F |
| clash-night | 3/3/2 | not read | **2.5/4/3** | 651-765 F; 854-905 F |
| ai-PROTAGONIST-100 | 5/5/4 | 4.5/4.5/3.5 | **3/3.5/2** | 982-1084 F (the old clash stretch is gone) |
| ai-7 | 3.5/3.5/2.5 | 3/3/3 | **3/3/3** | 728-781 F; 907-948 F |
| clash | passed | not read | **3/2.5/2** | 846-905 F, with the split opening |
| plumeice | 3/3/1 | 3/3/1.5 | **3/3/1.5** | 798-844 Z; 947-1003 Z |
| plumevolc | 3/3/2 | not read | **3/3/2** | 798-844 Z; 947-1003 Z; 1096-1152 Z |
| ai-PROTAGONIST-74 | 3/4.5/3 | 3.5/3.5/1.5 | **2/2.5/2 PASS** | |
| ring, four names | 2.5/3/2, red 0.5 | not read | **2.5/3/2.5, red 0.5 PASS** | |
| ring, three names | passed | not read | **2.5/2.5/2 PASS** | |
| signature | passed | not read | **1.5/2.5/1 PASS** | |
| collapse | passed | not read | **2/2.5/2 PASS** | |

Four clips are over only by a primary of 3 (ai-7, clash, plumeice, plumevolc): one change in a second too many.

**Collapse:** its worst second is not the tick-93 burst of falls (that reads about 1.5). It is around ticks 696-758 and 1346-1388.

**The nightly's rushcity value is not the clip's.** Window 4 moved the match, and the two rushcity windows were re-pinned (71e46521) to ticks 285 to 524. The nightly captures at 960x540 only, so it reads about 3 there. That comes from the picture size and a moved match; **it is not a fix**. The full read is still over: 4 and 4, at 1024x768 (ticks 641 to 699).

## Normal mode: not needed for a locked candidate

G4's own words say both modes. **Legal's RL-358** (`docs/legal/flash-normal-mode-ruling.md`) settles it: normal mode passes outright or not at all, and a build that ships with Reduce flashing **locked** is read in that mode alone. The friends' package and the site builds lock it. An unlocked build, or offering full effects to anyone else later, brings the normal half back, and the camera fixes below do nothing for it.

The release check is changed to match (parked: `docs/tools/pending/locked-record/`): a one-mode record counts only when the build's own data says locked, it is a build of that commit, and no route back to normal mode is found.

Normal-mode readings taken, kept for later. **None is needed for a locked candidate.**

| Clip | Build | Reading | For a locked candidate |
| :--- | :--- | :--- | :--- |
| ai-PROTAGONIST-100-normal, ticks 3001-3360 | 704a169f | FAIL 4/5/4 at 960x540, 3.5/4/4 at 1024x768 | not needed |
| rushcity-normal, full clip | 913f3587 | 4/4/3, over | not needed |

## Fixes, by cause

A fix must keep Orb's rules: no dissolves, fades, slow wipes, full-screen blur or markers over the fighters; a visible change goes through the look gate.

| Kind | Fix | State | What readings show | Needs Orb |
| :--- | :--- | :--- | :--- | :--- |
| F | **Option 0** (`reduced-pan-cap` + `reduced-pan-cap-flight`, Camera): any fast split pane eases at a capped rate | parked | alone (Camera's pair readings): rushcity 570 4 to 2; ticks 880-1020 stay 3; ai-9 602-715 stays 4.5; **rushcity 300-600 gets worse, 3 to 4** | look gate (a fleeing fighter rides near the pane's edge) |
| F | **Calm-ground trial** (Rendering, `calm-ground-trial`): calmer ground bands and skyline | parked, off | rushcity 880 3 to 1; ai-9 602-715 4.5 to 2.5; rushcity 570 stays 4 | yes: the ground goes darker and muddier |
| F | The two together (Rendering, `docs/rendering/runs/3486421c/`) | not landed | clears 2 of 3 windows; rushcity 570 reads 3 (pale houses against the sky, and the divider) | both of the above |
| F | `launch-hold-reduced` (Camera) | parked | reaches launches only, so few F windows | only if still wanted |
| F | Calmer windows and pale towers (Rendering) | **tried, not a lever** (d346c3e9) | helped some, cleared too little | no longer asked |
| D | `reduced-layout-calm` (Camera, e9100ace + grant da240591) | parked | full reads: signaturedummy RIVAL passes (2.5/3/3); ai-RIVAL-36 down to one stretch; no gain on rushcity or ai-9 | look gate |
| S | `reduced-no-shake` (Camera) | parked; its Tools grant needs a re-cut (mine) | not read yet (3 windows) | yes: a feel question ("power has weight") |
| L | `clash-steady` (VFX) | ready, held (8898c569) | **ai-RIVAL-100 1005-1060 may be the clash stretch it was held for**; VFX to confirm and read | passed the look gate |
| R | none proposed | | one stretch, ai-RIVAL-36 693-728 | |
| Z | none proposed | | three clips' worth: plumeice, plumevolc | |

**What this adds up to:** no set of parked fixes is known to pass. D, S and L look fixable. F is 21 of 33 stretches; the best pair so far clears 2 of 3 windows tried, and 18 F stretches have not been read with it.

## F: what's left

**Which clips** (worst of the four readings):

| Clip | F stretches | Over by (primary or the worse of the others) |
| :--- | :--- | :--- |
| ai-9 | 602-715, 804-826, 3042-3071, 3120-3176, 3394-3446, 3548-3582 | 2 |
| ai-RIVAL-107 | 3540-3597 | 2 |
| ai-RIVAL-100 | 2954-3044, 3187-3238, 3271-3353 | 2 |
| rushcity | 405-452, 641-699, 900-1001 | 1.5 |
| transform | 257-345 | 1 |
| clash-night | 651-765, 854-905 | 1 |
| ai-RIVAL-36 | 1735-1790 | 0.5 |
| ai-PROTAGONIST-100 | 982-1084 | 0.5 |
| ai-7 | 728-781, 907-948 | 0.5 |
| clash | 846-905 | 0.5 |

**What sweeps** (from stills; the analyser records ticks and pixel counts, not where): broad light and dark bands of dusk ground (rushcity's two worst); building faces, roofs and window grids (the most common); hill and cliff edges against the dark sky; cliff and crater bands.

**Method question, answered:** Legal's RL-373: the standard is silent on scrolling, so the work is on the scenery; no change to the analyser, a limit or a gate.

**Motion set-aside** on rushcity 641-699 and 900-1001 (`analyse-frames.js --set-aside`, 1024x768; RL-327, counts for no gate): it sets aside 0% in both. Most of the changed pixels stay counted as layers moving against each other (47% and 56% by window, 90% and 88% by frame); the rest as no match, a large step or a reversal. Both stretches are in a split screen, which may be why; not tested.

## Order of work

1. **Tools, running now:** the 23 clips not read on this code. About 4 to 5 hours of quiet machine. They may add causes.
2. **VFX:** is ai-RIVAL-100 1005-1060 the beam clash? If so, `clash-steady`.
3. **Orb, through the EP, one at a time, each with a picture:** the calmer dusk ground under Reduce flashing; then no camera shake.
4. **Camera and Rendering:** with the ground answered, option 0 and the trial read together on all F windows; then the pale houses against the sky and the divider (what is left in rushcity 570).
5. **Camera:** land `reduced-layout-calm` (D).
6. **Camera, Rendering:** Z (plumeice and plumevolc, ticks 798-1152). Nothing is proposed yet.
7. **Tools:** every build with a fix is read first on its windows (minutes each), then its clips in full.
8. Then the counting reading, below.

**Honest estimate:** F may not clear. About a week at best. If it does not, Orb chooses between a visibly calmer world under Reduce flashing and a later date.

## The night plan for the counting reading

**Start only when:** every clip that has failed reads as passing on the candidate's own build (a single failing row voids the record), and the picture is settled: the camera values, the trial switches and the packed data. Any change to the game (render, sim, data, ui, audio, art, project settings or the web preset) after the first capture voids all of it.

**Order**, riskiest first, so a failure shows early:

| Step | Clips | Captures | About |
| :--- | :--- | :--- | :--- |
| 1 | the clips that were over: ai-9, ai-RIVAL-100, ai-RIVAL-107, rushcity, transform, the two signaturedummy, ai-RIVAL-36, clash-night, ai-PROTAGONIST-100, ai-7, clash, plumeice, plumevolc, and any of the 23 that turn out over | 14 or more | 4 h |
| 2 | the other required clips, to 42 | up to 28 | 6 h |
| 3 | **seeds:** 1008, 1009 and 20 fresh ones (`node tools/flash/extra-seeds.mjs`), reduced mode; plus the recorded seed pick (`tools/flash/pick-seeds.mjs`) | 22 | 3 to 5 h |
| 4 | second captures of every clip whose worst second is above 2.0 | about 20 | 4.5 h |
| 5 | re-captures of sensitive clips (readings more than 1 apart) at another seed or variant | about 8 | 2 h |

**Hours:** about **20 to 24 of capture**, so **2 to 3 nights**. A full clip took 13.5 minutes on a quiet machine in this pass and up to 50 on a busy one. Steps 4 and 5 are estimates: they depend on the numbers read.

**From the machine:**
- On, not sleeping, through each night.
- No other captures, and no long Godot batches. One capture at a time, below normal priority.
- One export of the candidate commit, used for every clip. Main may move only in docs, tools, qa, research and prototype.
- Disk: about 0.6 GB a clip while its frames are kept; passing clips' frames are deleted, so 20 GB free is ample.

**Before the first night (mine, about an hour):** land `locked-record`; write and try the step that joins one-clip summaries into the record's one summary (not written yet); take the HUD rate (`ui/tools/hud_check.gd`) and the seed pick.

**After:** the pattern read (RL-328): stills with motion direction from the candidate, locked mode, to Legal. Then G21, the reading of the Windows and Linux programs themselves, once the package exists.

## How this was read

- Same clips, page words (`?flashcap=1&planet=7&meteor=loud&tiles=1`), sizes (960x540 and 1024x768) and scales as the baseline; each clip in full; one capture at a time, below normal priority.
- A stretch is a window over the pass line in any of the four readings. The stills are kept outside the repository: they show the fighters.
- Not proven: the kinds (from stills); that one capture of a clip is enough (the release check's margin rules ask for more on borderline clips).
- `docs/camera/launched-follow-calm.md` holds Camera's options in full.
