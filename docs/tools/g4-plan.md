# G4: the way to a passing reading on a candidate

Tools, 2026-12-03 (A2 job 3). Numbers are from full readings, Reduce flashing on, unless a row says otherwise: 29 clips on 913f3587 and 13 on 84f2563a (after s473). **All 42 are now read.** s473 moved no match (fighters' positions, hp, ki and state every half second are the same in the 41 clips that can be run headless), so both sets describe the same fights. Check: four passing clips with a count near the line, last read on 913f3587, were read again on 84f2563a (four names ring, signature, both mashdummy) and gave the same counts.

## Where it stands

| | |
| :--- | :--- |
| G4 | red |
| Pass line (Legal, RL-318) | primary at most 2.5; the 15%-lower count and the two-second memory at most 3 each; no red |
| What G4 needs | for a candidate with Reduce flashing **locked** (the friends' package is): the release reading of its **42 reduced clips**, plus the release rule's extra seeds, second captures and sensitive re-captures, plus the pattern read (RL-328). An unlocked build needs both modes |
| Read | all 42: **15 pass, 27 are over** (67 over-limit stretches) |
| Of the 27 | 6 are over only by a primary of 3 (ai-7, clash, plumeice, plumevolc, both blastdummy): one change in a second too many |
| Normal mode | not needed for a locked candidate (RL-358) |

No fix aimed at these counts has landed since the baseline (e8a6cd2c, on 81c44e52). Clips that moved did so because later golden windows made them different fights.

## The causes

Kinds are judged from stills; none is proven by switching its cause off, except where a trial below says so.

| Code | Cause | Owner | Stretches |
| :--- | :--- | :--- | :--- |
| F | The camera following or panning after a **fast fighter, mostly flying free** (not launched), across lit windows, pale houses and towers, hill edges or banded ground; mostly in a split pane | Camera (the motion), Rendering (the contrast) | 50 |
| Z | A slow zoom and pan over craters or a ruined city | Camera, Rendering | 8 |
| S | The picture stepping back and forth during a melee; looks like shake | Camera | 3 |
| R | Blast rings and hit blooms | VFX | 3 |
| D | The split or the cut-in panel opening, closing or swinging, mostly with a beam | Camera (VFX for the beam) | 2 |
| L | A beam clash's blooms pulsing | VFX | 1 |

**63 of the 67 are camera-driven** in whole or in part.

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

**The other 23** (no earlier column: first full reading on this code, or passed before):

| Clip (all `-reduced`) | Reading | Over-limit stretches (kind) |
| :--- | :--- | :--- |
| ai-RIVAL-15 | **7.5/7.5/3.5** | 1266-1356 F; 2441-2486 F, with a hit burst |
| ai-PROTAGONIST-8 | **5.5/5/3.5** | 711-787 F; 889-943 F; 2710-2771 F; 2811-2855 F; 3131-3158 F |
| ai-PROTAGONIST-13 | **5/7/6.5** | 2428-2539 F; 3487-3592 F |
| ai-39 | **4.5/4.5/5** | 2089-2134 F; 2627-2705 F; 3458-3571 F |
| ai-4 | **4/4/3** | 898-947 F; 2366-2489 F; 2686-2766 F; 2922-2982 F; 3037-3116 F |
| ai-PROTAGONIST-49 | **4/4/4** | 1186-1237 F; 1332-1378 F; 2358-2415 F; 2969-2999 F; 3082-3141 F |
| ai-104 | **4/4/3.5** | 2273-2381 F |
| ai-PROTAGONIST-4 | **4/4/3** | 540-556 F; 2193-2273 F |
| ai-43 | **4/4/2.5** | 3214-3291 F, with the cut-in panel |
| ai-106 | **3.5/5/3** | 2090-2149 F; 2334-2387 F; 2515-2568 F |
| plumedesert | **3/4/2** | 639-689 Z; 797-844 Z; 947-1003 Z |
| blastdummy PROTAGONIST | **3/3/3** | 937-978 R |
| blastdummy RIVAL | **3/3/2** | 1430-1482 R |
| pass: mash 1.5/1.5/0.5, mashcity 1/1/0.5, signaturecity 1.5/2.5/0.5, mashdummy PROTAGONIST 2/3/2.5, mashdummy RIVAL 2/3/2, launchai 2/2/2, clashcity 1/2.5/1, ai-PROTAGONIST-98 2/3/2, ai-RIVAL-29 2.5/2.5/2, ai-RIVAL-88 2/2/1 | | |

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
| L | `clash-steady` (VFX) | ready (8898c569), not landed | **ai-RIVAL-100 1005-1060 is the clash, and the patch passes it** at both sizes (VFX, `docs/vfx/runs/b4a2e73a/`) | passed the look gate |
| R | none proposed | | ai-RIVAL-36 693-728 and both blastdummy clips | |
| Z | none proposed | | plumeice, plumevolc, plumedesert (the same dummy scene on three grounds) | |

**What this adds up to:** no set of parked fixes is known to pass. D, S and L look fixable. F is 50 of 67 stretches; the best pair so far clears 2 of 3 windows tried, and 47 F stretches have not been read with it.

## F: what's left

**Which clips:** 20 of the 27 that are over have at least one F stretch (the tables above give the ticks). The worst are the ones read last: ai-RIVAL-15, ai-PROTAGONIST-8 and ai-PROTAGONIST-13, all fast flight in a split screen past towers and house rows.

**What sweeps** (from stills; the analyser records ticks and pixel counts, not where): broad light and dark bands of dusk ground (rushcity's two worst); building faces, roofs and window grids (the most common); hill and cliff edges against the dark sky; cliff and crater bands.

**Method question, answered:** Legal's RL-373: the standard is silent on scrolling, so the work is on the scenery; no change to the analyser, a limit or a gate.

**Motion set-aside** on rushcity 641-699 and 900-1001 (`analyse-frames.js --set-aside`, 1024x768; RL-327, counts for no gate): it sets aside 0% in both. Most of the changed pixels stay counted as layers moving against each other (47% and 56% by window, 90% and 88% by frame); the rest as no match, a large step or a reversal. Both stretches are in a split screen, which may be why; not tested.

## Order of work

1. **Orb, through the EP, one at a time, each with a picture:** the calmer dusk ground under Reduce flashing; then no camera shake.
2. **Camera and Rendering:** with the ground answered, option 0 and the trial read together on all F windows, starting with ai-RIVAL-15 1266-1356, ai-PROTAGONIST-8 711-787 and ai-PROTAGONIST-13 2428-2539; then the pale houses against the sky and the divider (what is left in rushcity 570).
3. **VFX:** land `clash-steady` (L); then the blast rings (R).
4. **Camera:** land `reduced-layout-calm` (D).
5. **Camera, Rendering:** Z (the three plume scenes, ticks 640-1152). Nothing is proposed yet.
6. **Tools:** every build with a fix is read first on its windows (minutes each), then its clips in full.
7. Then the counting reading, below.

**Honest estimate:** with 27 of 42 over, I do not expect the parked fixes to get there. F needs a change that acts on every fast flight, not window by window, and all 42 must pass on one build. A week is no longer realistic unless the first read of option 0 with the trial on the three worst windows is much better than expected. If it is not, Orb chooses between a visibly calmer world or camera under Reduce flashing and a later date. That choice is worth putting early.

## The night plan for the counting reading

**Start only when:** every clip that has failed reads as passing on the candidate's own build (a single failing row voids the record), and the picture is settled: the camera values, the trial switches and the packed data. Any change to the game (render, sim, data, ui, audio, art, project settings or the web preset) after the first capture voids all of it.

**Order**, riskiest first, so a failure shows early:

| Step | Clips | Captures | About |
| :--- | :--- | :--- | :--- |
| 1 | the 27 clips that are over today (the tables above), worst first | 27 | 8 h |
| 2 | the 15 that pass today | 15 | 3 h |
| 3 | **seeds:** 1008, 1009 and 20 fresh ones (`node tools/flash/extra-seeds.mjs`), reduced mode; plus the recorded seed pick (`tools/flash/pick-seeds.mjs`) | 22 | 3 to 5 h |
| 4 | second captures of every clip whose worst second is above 2.0 | about 20 | 4.5 h |
| 5 | re-captures of sensitive clips (readings more than 1 apart) at another seed or variant | about 8 | 2 h |

**Hours:** about **20 to 24 of capture**, so **2 to 3 nights**. A full clip took 13.5 minutes on a quiet machine in this pass and up to 50 on a busy one. Steps 4 and 5 are estimates: they depend on the numbers read.

**From the machine:**
- On, not sleeping, through each night.
- No other captures, and no long Godot batches. One capture at a time, below normal priority.
- One export of the candidate commit, used for every clip. Main may move only in docs, tools, qa, research and prototype.
- Disk: about 0.6 GB a clip while its frames are kept; passing clips' frames are deleted, so 20 GB free is ample.

**Before the first night (mine, about an hour):** land `locked-record` (parked, still applies); write and try the step that joins one-clip summaries into the record's one summary (not written yet); take the HUD rate (`ui/tools/hud_check.gd`) and the seed pick.

**After:** the pattern read (RL-328): stills with motion direction from the candidate, locked mode, to Legal. Then G21, the reading of the Windows and Linux programs themselves, once the package exists.

## How this was read

- Same clips, page words (`?flashcap=1&planet=7&meteor=loud&tiles=1`), sizes (960x540 and 1024x768) and scales as the baseline; each clip in full; one capture at a time, below normal priority.
- A stretch is a window over the pass line in any of the four readings. The stills are kept outside the repository: they show the fighters.
- Not proven: the kinds (from stills); that one capture of a clip is enough (the release check's margin rules ask for more on borderline clips).
- `docs/camera/launched-follow-calm.md` holds Camera's options in full.
