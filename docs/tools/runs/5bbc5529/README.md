# The locked-mode clips, read on 5bbc5529c (2026-12-09)

Sprint A2 job 3, second read. Reduce flashing on (RL-358). Compared with the read on 86d0af0cb (docs/tools/runs/86d0af0c, committed b2f45a591). Main now holds window 10 (the hovering start, the golden at ad8cf006), the ground rebake in fair order, and Rendering's three ground contrast knobs, all off. No shipped code changed.

**22 of 42 clips were read.** The run had to be finished by 17:30 Pacific (Orb plays the LAN test at about 18:00), so the other 20 were not read. They are listed at the end. **G4 cannot be called on this read**: the lanes took the clips that did not pass last time first, so these are not a sample of the set (19 of the 22 failed last time).

## Result, on the clips read

| | 86d0af0cb (same clips) | 5bbc5529c |
| :--- | :--- | :--- |
| Pass | 2 | 8 |
| Fail (over 3 anywhere) | 19 | 13 |
| Over the gate only | 1 | 1 |

Red flashes: none in any clip. Of the 22: 6 went from not passing to pass, 0 from pass to not passing, 14 not passing before and now, 2 passed both times.

## This is still not a like-for-like comparison

The golden moved with window 10 (the hovering start), so the computer-match (`ai-`) fights are different fights from the 86d0af0cb read, and I did not replay both builds to check which scripted clips still play the same moves; a change of state is a different fight or view being read, not a proven fix or regression. The same was true last time. Where a clip reads the same numbers and the same over-the-line ticks as before (plumeice 633-685, signaturecity 1364-1392, rushcity 1288-1351, ring four names 2728-2791), the same stretch is probably still there. The "Scene" column is the mark from the 86d0af0cb read (moved / higher / same, against d493a7f1); I did not replay the staging on 5bbc5529c (that is one headless job of about 25 minutes, after the 17:30 stop), so whether a city scene moved again is **not marked here**.

## Every clip read

Counts are primary / 15% lower / 2 s memory, worst of the readings. Pass line (RL-318): primary at most 2.5, both others at most 3, no red.

| Clip (all `-reduced`) | Scene (86d0af0cb mark) | 86d0af0cb | 5bbc5529c | Over the line now (ticks) |
| :--- | :--- | :--- | :--- | :--- |
| clash | higher | FAIL 3.5/4/3 | pass 2.5/2.5/2.5 |  |
| rushcity | moved | FAIL 4/5/4 | FAIL 4/5/4 | 187-236 (primary 4, 15% 4, 2 s 4); 1288-1351 (primary 4, 15% 5) |
| transform | same | FAIL 3.5/3.5/3.5 | FAIL 4/4/3 | 256-343 (primary 4, 15% 4); 1240-1297 (15% 3.5) |
| collapse | moved | FAIL 3/3.5/2.5 | FAIL 2.5/3.5/2.5 | 333-378 (15% 3.5) |
| ring, three names | higher | FAIL 4.5/4.5/4.5 | FAIL 3.5/3.5/3.5 | 2788-2948 (2 s 3.5, primary 3.5, 15% 3.5); 2981-3039 (15% 3.5, primary 3.5); 3148-3212 (2 s 3.5, 15% 3.5, primary 3.5) |
| ring, four names | higher | FAIL 2.5/3.5/2 | FAIL 2.5/3.5/2.5 | 2728-2791 (15% 3.5) |
| signaturedummy-RIVAL | moved | FAIL 3/4/3 | FAIL 4/4/4 | 1322-1384 (15% 4); 3394-3453 (15% 4, primary 4, 2 s 4); 4475-4553 (15% 3.5, primary 3) |
| blastdummy-PROTAGONIST | higher | FAIL 3/4/1.5 | FAIL 5/5/5 | 807-875 (15% 5, primary 5, 2 s 5) |
| blastdummy-RIVAL | higher | FAIL 3/3/3.5 | FAIL 3/4/3.5 | 599-677 (2 s 3.5, primary 3, 15% 4) |
| plumeice | same | FAIL 2.5/3.5/2.5 | FAIL 2.5/3.5/2.5 | 633-685 (15% 3.5) |
| ai-4 | higher | FAIL 4.5/5/5.5 | pass 2.5/2.5/2.5 |  |
| ai-39 | higher | FAIL 5.5/5/5.5 | pass 2/2.5/2 (once) |  |
| ai-104 | higher | FAIL 5/5/4 | pass 2.5/2.5/2.5 |  |
| ai-106 | higher | FAIL 3/4/2.5 | FAIL 4.5/4.5/4 | 616-668 (primary 3); 2155-2222 (primary 3); 3258-3317 (primary 3); 3501-3585 (primary 4.5, 15% 4.5, 2 s 4) |
| ai-PROTAGONIST-98 | higher | FAIL 4/4.5/4.5 | FAIL 3.5/3.5/3.5 | 1241-1282 (primary 3); 1449-1524 (15% 3.5, primary 3.5, 2 s 3.5) |
| ai-PROTAGONIST-100 | higher | FAIL 5.5/6.5/5.5 | pass 2.5/2.5/1.5 |  |
| ai-PROTAGONIST-8 | higher | FAIL 4/4/3 | FAIL 5/5/4 | 1612-1675 (15% 3.5, primary 3); 2443-2469 (primary 3); 2530-2635 (primary 5, 15% 5, 2 s 4) |
| ai-PROTAGONIST-13 | higher | FAIL 2.5/4/2.5 | FAIL 4.5/4.5/4.5 | 1740-1795 (primary 3, 15% 4); 2117-2185 (15% 4.5, primary 4.5, 2 s 4.5); 2323-2390 (primary 3) |
| clash-night | higher | FAIL 3.5/4/3 | pass 2.5/2.5/2.5 |  |
| signaturecity | moved | over 3/3/3 | over 3/3/3 | 1364-1392 (primary 3) |
| ai-7 | higher | pass 2/2/2 (once) | pass 2/2.5/2 (once) |  |
| ai-9 | higher | pass 1.5/1.5/1 (once) | pass 1/1.5/1 (once) |  |

## What this says about G4

- Of the 22 clips read, 6 now pass that did not before (clash, ai-4, ai-39, ai-104, ai-PROTAGONIST-100, clash-night), and 0 stopped passing (none).
- Still not passing: rushcity, transform, collapse, ring, three names, ring, four names, signaturedummy-RIVAL, blastdummy-PROTAGONIST, blastdummy-RIVAL, plumeice, ai-106, ai-PROTAGONIST-98, ai-PROTAGONIST-8, ai-PROTAGONIST-13, signaturecity.
- The passing clips that were read ONCE (ai-7, ai-9, ai-39) are the staged rule for computer-match clips whose primary is under 2.5 (Legal 2026-10-30).
- A pass in an `ai-` clip says that fight is calm, not that the camera cause is fixed: the pass count on this set has moved with which fights the seeds produce. The scripted clips are the closer evidence: clash and clash-night now pass (at 2.5, the line itself), while rushcity, transform, collapse, plumeice, signaturecity and the blast and signature dummy scenes still fail or sit over the gate.

## Not read (stopped at 17:30)

| Clip | Scene | 86d0af0cb |
| :--- | :--- | :--- |
| ai-RIVAL-15 | higher | FAIL 5/5/5 |
| ai-RIVAL-29 | higher | FAIL 3/4/3 |
| ai-RIVAL-107 | higher | FAIL 2.5/3.5/2.5 |
| ai-RIVAL-88 | higher | FAIL 3/3.5/3 |
| ai-RIVAL-100 | higher | FAIL 2.5/2.5/3.5 |
| signaturedummy-PROTAGONIST | moved | over 3/3/3 |
| ai-PROTAGONIST-4 | higher | over 3/3/2 |
| mash | higher | pass 1.5/1.5/1 |
| mashcity | moved | pass 1.5/1.5/0.5 |
| signature | higher | pass 1.5/2.5/2 |
| mashdummy-PROTAGONIST | higher | pass 2/2.5/2.5 |
| mashdummy-RIVAL | higher | pass 2.5/2.5/2 |
| launchai | higher | pass 2.5/2.5/2 |
| clashcity | moved | pass 1.5/1.5/2 |
| plumedesert | same | pass 2.5/2.5/2.5 |
| plumevolc | same | pass 2.5/2.5/2.5 |
| ai-43 | higher | pass 2/2/2 (once) |
| ai-PROTAGONIST-74 | higher | pass 2.5/2.5/2.5 |
| ai-PROTAGONIST-49 | higher | pass 2/2.5/2 (once) |
| ai-RIVAL-36 | higher | pass 2/3/1.5 (once) |

## Method

- Web export of a clean tree at 5bbc5529c (import, build info, release export, each with its own temp folder). Page words `flashcap=1&planet=7&meteor=loud&tiles=1`, as the last read.
- `tools/flash/run-pixels.mjs`, one clip at a time in each of two lanes, below normal priority, each clip with a time limit; a lane started a clip only if it could end before 17:30 (its time last time x 1.4), so shorter clips were taken when a long one would not fit.
- Read once at 960x540 where the primary was under 2.5 (the staged rule): ai-39, ai-7, ai-9. Every other clip has four readings.
- Stills of the over-limit stretches show characters, so they stay outside the repository. No cause was proved by switching it off. The release rule's extra seeds, second captures and the pattern read (RL-328) were not run.
- Numbers per clip: `readings.json` beside this file.
