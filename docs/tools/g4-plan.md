# G4: the way to a passing reading on a candidate

Tools, 2026-12-03 (A2 job 3); the fresh read on d493a7f1 of 2026-12-06 is the section "Fresh read on d493a7f1" below and supersedes the 913f3587 tables. Numbers in the older tables are from full readings, Reduce flashing on, unless a row says otherwise: 29 clips on 913f3587 and 13 on 84f2563a (after s473). **All 42 are now read.** s473 moved no match (fighters' positions, hp, ki and state every half second are the same in the 41 clips that can be run headless), so both sets describe the same fights. Check: four passing clips with a count near the line, last read on 913f3587, were read again on 84f2563a (four names ring, signature, both mashdummy) and gave the same counts.

## Where it stands

| | |
| :--- | :--- |
| G4 | red |
| Pass line (Legal, RL-318) | primary at most 2.5; the 15%-lower count and the two-second memory at most 3 each; no red |
| What G4 needs | for a candidate with Reduce flashing **locked** (the friends' package is): the release reading of its **42 reduced clips**, plus the release rule's extra seeds, second captures and sensitive re-captures, plus the pattern read (RL-328). An unlocked build needs both modes |
| Read | **on 86d0af0cb (2026-12-08, all 42): 15 pass, 24 fail, 3 over the gate** ([runs/86d0af0c](runs/86d0af0c/README.md), the current table). Before it, d493a7f1: 24 pass, 14 fail, 4 over (the section below). The older read, on 913f3587 and 84f2563a: 15 pass, 27 over (67 stretches); its tables further down are history |
| Of the 27 | 6 are over only by a primary of 3 (ai-7, clash, plumeice, plumevolc, both blastdummy): one change in a second too many |
| Normal mode | not needed for a locked candidate (RL-358) |

No fix aimed at these counts has landed since the baseline (e8a6cd2c, on 81c44e52). Clips that moved did so because later golden windows made them different fights.

## Fresh read on d493a7f1 (2026-12-06), superseded on 2026-12-08 by runs/86d0af0c

All 42 clips, full length, Reduce flashing on, the nightly's page words, both sizes (960x540 and 1024x768) at four readings a clip, the worst counted; one capture at a time, below normal priority, on this PC's graphics card. **Staged AI clips:** run-pixels reads an AI-seed clip once, at 960x540 full size, when that primary is under 2.5, and adds the rest of the four only from 2.5 (Legal, 2026-10-30; `--all-readings` turns it off). Ten passing clips were read that way, once: ai-RIVAL-15, ai-PROTAGONIST-8, ai-RIVAL-100, ai-39, ai-4, ai-106, ai-PROTAGONIST-100, ai-PROTAGONIST-98, ai-RIVAL-29, ai-RIVAL-88 (primary 1.5 to 2, area-15% up to 2.5). The other 32 have all four readings. d493a7f1 is window 6's main (the game files are the same on main since). Counts are primary / 15% lower / 2 s memory. Ticks are 60 a second.

| | |
| :--- | :--- |
| Pass | **24** |
| Fail (over 3 anywhere) | **14** |
| Over the gate only (primary 3, both sensitivity counts at most 3) | **4** (the three plume scenes and ai-PROTAGONIST-49) |
| Red | 0 everywhere, except ring-four-names at 0.5 (as before; the tool counts it as a pass) |

Against the older read (15 pass, 27 over on 913f3587 and 84f2563a): **nine more clips pass and the worst counts fell** (ai-RIVAL-15 7.5 to 2; ai-PROTAGONIST-13 5/7/6.5 to 3.5/3.5/4.5; ai-PROTAGONIST-8, ai-39, ai-4, ai-104, ai-106, rushcity, both blastdummy and clash). **No camera or look fix landed in that time that is aimed at these counts.** The clips changed because windows 4, 5 and 6 moved the matches (the computer's play), so they are different fights. Treat the improvement as a different draw, not a cure: the same kind of stretch is still there in 18 clips.

**Clips not passing** (worst reading; every stretch over the line, with the sizes that show it):

| Clip (all `-reduced`) | State | Reading | Stretches (ticks; what counts) |
| :--- | :--- | :--- | :--- |
| ai-PROTAGONIST-74 | FAIL | **5.5/5.5/5.5** | 2870-2944 (all three) |
| transform | FAIL | 3.5/5/2 | 256-321 (primary 3.5, 15% 5) |
| ai-PROTAGONIST-13 | FAIL | 3.5/3.5/4.5 | 1132-1149 (primary 3); 2444-2512 (15% 3.5, 2 s 4.5, primary 3.5) |
| ai-9 | FAIL | 4.5/4.5/3.5 | 156-215 (3.5); 602-715 (4.5, 15% 4.5, 2 s 3.5); 792-826 (3); 964-979 (3) |
| ai-43 | FAIL | 4.5/4.5/4 | 994-1062 (3.5); 1107-1178 (4.5, 15% 4.5, 2 s 4) |
| ai-7 | FAIL | 3.5/4.5/3 | 1207-1244 (3); 1294-1386 (3.5, 15% 4.5); 2462-2492 (3); 2972-3031 (3); 3263-3300 (3, 15% 4); 3466-3507 (3) |
| ai-RIVAL-36 | FAIL | 3.5/4.5/3.5 | 3188-3297 (15% 4.5, primary 3.5, 2 s 3.5) |
| collapse | FAIL | 3/4/4 | 741-839 (2 s 4, 15% 4, primary 3); 927-971 (primary 3, 2 s 3.5); 1031-1128 (15% 3.5, primary 3) |
| ai-RIVAL-107 | FAIL | 3.5/4/3 | 2684-2742 (15% 4, primary 3); 3087-3146 (primary 3.5, 15% 3.5) |
| ai-PROTAGONIST-4 | FAIL | 3/4/3 | 2256-2329 (15% 4, primary 3) |
| signaturedummy RIVAL | FAIL | 3.5/4/3.5 | 920-977 (15% 4, primary 3); 1065-1113 (15% 3.5); 2368-2424 (2 s 3.5); 3521-3590 (3.5); 5019-5073 (2 s 3.5) |
| signaturedummy PROTAGONIST | FAIL | 3.5/4/3.5 | 921-977 (15% 4, primary 3); 1065-1112 (15% 3.5); 2368-2424 (2 s 3.5); 3474-3590 (3.5) |
| clash-night | FAIL | 2.5/3.5/2.5 | 651-716 (15% 3.5, at 1024x768 only) |
| ring, three names | FAIL | 3/3.5/3 | 2604-2659 (15% 3.5); 3178-3200 (primary 3) |
| ai-PROTAGONIST-49 | over gate | 3/2.5/3 | 1956-2004 (primary 3, 960x540) |
| plumedesert, plumeice, plumevolc | over gate | 3/3/1.5 each | 648-688 and 799-854 (primary 3, 960x540 at scale 2) |

**The 24 that pass:** ai-RIVAL-15 2/2/2, ai-PROTAGONIST-8 2/2/2, ai-RIVAL-100 2/2/1.5, ai-39 1.5/2/1.5, rushcity 2/2/1, ai-104 2.5/2.5/2.5, ai-4 1.5/2.5/1, ai-106 2/2/2, ai-PROTAGONIST-100 2/2/1.5, blastdummy PROTAGONIST 2.5/3/2, blastdummy RIVAL 2/2/2, clash 2.5/2.5/2.5, clashcity 1/2/0.5, launchai 2.5/2.5/1, mash 1.5/1.5/0.5, mashcity 1/1/0.5, mashdummy PROTAGONIST 2/2/1, mashdummy RIVAL 2/3/2, ring four names 2.5/3/2.5 (red 0.5), signature 2.5/2.5/1, signaturecity 2/2/2.5, ai-PROTAGONIST-98 2/2/2, ai-RIVAL-29 1.5/1.5/1.5, ai-RIVAL-88 1.5/2.5/1.5. Six of them read exactly 2.5 on the primary reading (ai-104, clash, launchai, signature, blastdummy PROTAGONIST, ring four names): one change in a second too many fails them, so they are not safe.

**What is on screen** (short re-captures of the stretch, 1024x768, picture kept outside the repository). Only three of the ten windows retried reproduced their stretch; the other seven read 0.5 to 2 (below), so the cause of those is not seen here:
- **ai-PROTAGONIST-74, 2870-2944 (the worst, read 4 in the window).** A beam signature: the cut-in panel closing, then the camera running along a pale ridge against the dark sky as the struck fighter is carried off, with the beam alert chip. Kind D with F.
- **ai-9, 602-715 (read 4.5).** Split screen, both fighters flying fast through the city: the camera follows each past huge pale towers with lit windows, the divider between the panes. Kind F, exactly the case the plan names.
- **signaturedummy PROTAGONIST, 3474-3590 (read 3 in the window; the clip reads 3.5).** The split divider swinging across the screen (diagonal, then straight) as one fighter is flung past pale towers and a ruined block. Kind D with F. The RIVAL clip has the same ticks, so the same kind.
- **Did not reproduce as a window** (read 0.5 to 2, passing): ai-43 1100-1190, transform 250-330, ai-RIVAL-36 3185-3305, ai-7 1290-1390, signaturedummy 915-985, ai-PROTAGONIST-13 2440-2520, ai-PROTAGONIST-4 2250-2335. They do read over the line in the full clip, so something from the picture before the window matters (a camera that eases over the seconds before it, or the picture clock), and a window cut from the match does not hold it. **A stretch must be read in the full clip.** (The run-pixels size fault is a separate matter; both are on the Tools list.) plumedesert could not be re-captured as a window (the capture failed on the scene; not a clip of seed type).

**Collapse step (bisected 2026-12-06):** the full collapse-reduced clip reads 3/4/4 on 59ddae54, d8e2966f, d493a7f1 (Tools) and on 6c843db1 (VFX; 2/2/1.5 on bb14dc26). Window 5 (514638f1..f674af00, 31 commits) was bisected with full reads at both sizes:

| Commit | What it is | Reading (primary / 15% / 2 s) |
| :--- | :--- | :--- |
| 514638f1 | before window 5 | 2 / 2.5 / 2 pass |
| 7d942f58 (15) | Encounter: zip-chain-refund | 2 / 2.5 / 1.5 pass |
| **3d2d1956 (16)** | **Encounter: zip-straight-ticks** (`sim/director/zip.gd`, 3 lines) | **3 / 3 / 3 over the gate** (first bad) |
| fec033ca (17) | Encounter: brawl-exit grant | 3 / 3 / 3 over the gate |
| ee68d8b3 (19) | World: crater-flatten-data (`data/biomes/craters.json`, one line) | 3 / 4 / 4 fail |
| a0cea3f8 (23) | Simulation: blast-cost | 3 / 4 / 4 fail |
| f674af00 (31) | the end of window 5 | 3 / 4 / 4 fail |

- **First crossing: 3d2d1956, Encounter's zip-straight-ticks, a sim change to the match** (3 lines in `zip.gd`). It is not Camera's: Camera's two window 5 patches (1f133c35, d9bc1198, commits 28 and 29) come after it, and the clip was already over the gate before them. The clip is a computer-against-computer match with staged blasts, so a change to how the computer flies moves what the camera follows; the worst stretches are the same camera-driven kind (no staged blast).
- **A second step, 3/3/3 to 3/4/4, lies in commits 18 to 19** (Encounter's brawl-exit, 8f2b6b25, which changes `zip.gd` and `brawl.gd`, or World's one-line craters.json, ee68d8b3). Commit 18 was not read; a sixth read would say which.
- **Owner:** the step is Encounter's match change, so the collapse clip's reading moved with the fight, not with a camera or look change. The F stretches it now shows are the same kind as the other camera-driven clips, so Camera and Rendering's G4 trial still covers them, but there is no collapse-only camera fault to fix, and no revert is asked: the new play is Encounter's design.

## The causes (from the 913f3587 read; kinds of the new stretches are above)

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
| collapse | passed | not read | **2/2.5/2 PASS** (STALE: now 3/4/4 FAIL on d493a7f1; the step is in 913f3587..59ddae54, camera-driven) | |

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

**Collapse (STALE, 2026-12-06):** this note is of 913f3587. On d493a7f1 the worst stretches are at ticks 741-839, 927-971 and 1031-1128 (3/4/4, below).

**The nightly's rushcity value is not the clip's.** Window 4 moved the match, and the two rushcity windows were re-pinned (71e46521) to ticks 285 to 524. The nightly captures at 960x540 only, so it reads about 3 there. That comes from the picture size and a moved match; **it is not a fix**. The full read was over at 4 and 4 on 913f3587 (ticks 641 to 699). STALE: on d493a7f1 rushcity reads 2/2/1 (pass) in the full clip, and the nightly window reads 2/2/1 in both modes.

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
