# The rest of the locked-mode clips, read on 8a36c8644 (2026-12-09 night)

Sprint A2 job 3, third part. Reduce flashing on (RL-358). This reads the **20 clips the 5bbc5529 read did not reach**, on main 8a36c8644, and replays the staging of all 42 clips on the same build. Together with docs/tools/runs/5bbc5529 (22 clips) that is all 42. Compared with the read on 86d0af0cb (docs/tools/runs/86d0af0c, committed b2f45a591). No shipped code changed.

**The two builds are the same game.** 8a36c8644 differs from 5bbc5529c outside docs in one file, a UI check script (`ui/tools/hud_check.gd`) the game does not load. I compared the two web builds byte by byte: 130 of 12.5 million bytes differ (the commit label in the build info, the scene files' import ids and their file hashes), the engine file is identical. So the 22 clips read on 5bbc5529c and the 20 read here are one build, and I count them together.

## Result on all 42 clips

| | 86d0af0cb | now (22 on 5bbc5529c, 20 on 8a36c8644) |
| :--- | :--- | :--- |
| Pass | 15 | 19 |
| Fail (over 3 anywhere) | 24 | 20 |
| Over the gate only | 3 | 3 |

Red flashes: none in any clip. **This does not clear G4, and it is not a like-for-like read** (next section): 20 of 42 fail. The 86d0af0cb numbers were read before window 10 (the hovering start), so most of the 42 are different fights now (next section).

## The 20 clips read here

| | 86d0af0cb (same clips) | 8a36c8644 |
| :--- | :--- | :--- |
| Pass | 13 | 11 |
| Fail (over 3 anywhere) | 5 | 7 |
| Over the gate only | 2 | 2 |

Of these 20: 3 went from not passing to pass (ai-RIVAL-15, ai-RIVAL-88, ai-RIVAL-100), 5 from pass to not passing (mashdummy-RIVAL, plumedesert, ai-43, ai-PROTAGONIST-74, ai-PROTAGONIST-49), 4 not passing before and now, 8 passed both times. Unlike the first 22 (picked because they failed before), these 20 are the clips that were left, so they are the closer picture of the set: they were mostly passing last time (13 of 20), and 8 of those still pass.

## Is it the same fight? (the staging replay)

I replayed the staging (the fighters' places and the camera, tick by tick, no pictures) of all 42 clips on 8a36c8644 and set it beside the same replay on 86d0af0cb. Result:

- **39 of 42 clips start with both fighters 412 units higher** (sideways 0), from tick 0. That is window 10's hovering start. From tick 0 the fight is a different fight, scripted clips included, so a changed reading in those 39 clips is a different fight on screen, not proof of a cause. In the ones where the fight and camera differ from tick 0 only a little (a few per cent of ticks, e.g. mashcity, signaturecity) the two builds are close; in the rest they differ for most of the clip.
- **Three clips start the same**: transform, ring (three names) and ring (four names). Transform has the same fight and the same camera on both builds, tick by tick. Ring (four names) is the same fight and the same camera. Ring (three names) is the same fight but the camera differs from tick 0 (about 7 per cent of ticks).
- No city scene moved sideways this time (an earlier read had some that did).

### Transform: same fight, same camera, worse reading

Transform reads **3.5/3.5/3.5 on 86d0af0cb and 4/4/3 now**, with the same fighters and the same camera on both. So what changed is what is drawn. **A likely cause (not confirmed): window 11's fair rebake and calm rebuild changed how the ground is drawn**, which fits transform going from 3.5 to 4 with the same fight and camera. I did not switch it off to test it, so treat it as the leading guess, not a finding.

## Every clip, now

Counts are primary / 15% lower / 2 s memory, worst of the readings. Pass line (RL-318): primary at most 2.5, both others at most 3, no red. "Scene" is the staging mark against 86d0af0cb: "higher" = both fighters start 412 units higher, so a different fight from tick 0.

| Clip (all `-reduced`) | Scene | 86d0af0cb | now | Read on | Over the line now (ticks) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| clash | higher | FAIL 3.5/4/3 | pass 2.5/2.5/2.5 | 5bbc5529 |  |
| rushcity | higher | FAIL 4/5/4 | FAIL 4/5/4 | 5bbc5529 | 187-236 (primary 4, 15% 4, 2 s 4); 1288-1351 (primary 4, 15% 5) |
| transform | same | FAIL 3.5/3.5/3.5 | FAIL 4/4/3 | 5bbc5529 | 256-343 (primary 4, 15% 4); 1240-1297 (15% 3.5) |
| collapse | higher | FAIL 3/3.5/2.5 | FAIL 2.5/3.5/2.5 | 5bbc5529 | 333-378 (15% 3.5) |
| ring, three names | same fight, camera differs | FAIL 4.5/4.5/4.5 | FAIL 3.5/3.5/3.5 | 5bbc5529 | 2788-2948 (2 s 3.5, primary 3.5, 15% 3.5); 2981-3039 (15% 3.5, primary 3.5); 3148-3212 (2 s 3.5, 15% 3.5, primary 3.5) |
| ring, four names | same | FAIL 2.5/3.5/2 | FAIL 2.5/3.5/2.5 | 5bbc5529 | 2728-2791 (15% 3.5) |
| signaturedummy-RIVAL | higher | FAIL 3/4/3 | FAIL 4/4/4 | 5bbc5529 | 1322-1384 (15% 4); 3394-3453 (15% 4, primary 4, 2 s 4); 4475-4553 (15% 3.5, primary 3) |
| blastdummy-PROTAGONIST | higher | FAIL 3/4/1.5 | FAIL 5/5/5 | 5bbc5529 | 807-875 (15% 5, primary 5, 2 s 5) |
| blastdummy-RIVAL | higher | FAIL 3/3/3.5 | FAIL 3/4/3.5 | 5bbc5529 | 599-677 (2 s 3.5, primary 3, 15% 4) |
| plumeice | higher | FAIL 2.5/3.5/2.5 | FAIL 2.5/3.5/2.5 | 5bbc5529 | 633-685 (15% 3.5) |
| ai-4 | higher | FAIL 4.5/5/5.5 | pass 2.5/2.5/2.5 | 5bbc5529 |  |
| ai-39 | higher | FAIL 5.5/5/5.5 | pass 2/2.5/2 (once) | 5bbc5529 |  |
| ai-104 | higher | FAIL 5/5/4 | pass 2.5/2.5/2.5 | 5bbc5529 |  |
| ai-106 | higher | FAIL 3/4/2.5 | FAIL 4.5/4.5/4 | 5bbc5529 | 616-668 (primary 3); 2155-2222 (primary 3); 3258-3317 (primary 3); 3501-3585 (primary 4.5, 15% 4.5, 2 s 4) |
| ai-PROTAGONIST-98 | higher | FAIL 4/4.5/4.5 | FAIL 3.5/3.5/3.5 | 5bbc5529 | 1241-1282 (primary 3); 1449-1524 (15% 3.5, primary 3.5, 2 s 3.5) |
| ai-PROTAGONIST-100 | higher | FAIL 5.5/6.5/5.5 | pass 2.5/2.5/1.5 | 5bbc5529 |  |
| ai-PROTAGONIST-8 | higher | FAIL 4/4/3 | FAIL 5/5/4 | 5bbc5529 | 1612-1675 (15% 3.5, primary 3); 2443-2469 (primary 3); 2530-2635 (primary 5, 15% 5, 2 s 4) |
| ai-PROTAGONIST-13 | higher | FAIL 2.5/4/2.5 | FAIL 4.5/4.5/4.5 | 5bbc5529 | 1740-1795 (primary 3, 15% 4); 2117-2185 (15% 4.5, primary 4.5, 2 s 4.5); 2323-2390 (primary 3) |
| clash-night | higher | FAIL 3.5/4/3 | pass 2.5/2.5/2.5 | 5bbc5529 |  |
| signaturecity | higher | over 3/3/3 | over 3/3/3 | 5bbc5529 | 1364-1392 (primary 3) |
| ai-7 | higher | pass 2/2/2 (once) | pass 2/2.5/2 (once) | 5bbc5529 |  |
| ai-9 | higher | pass 1.5/1.5/1 (once) | pass 1/1.5/1 (once) | 5bbc5529 |  |
| ai-RIVAL-15 | higher | FAIL 5/5/5 | pass 2.5/2.5/2.5 | 8a36c864 |  |
| ai-RIVAL-29 | higher | FAIL 3/4/3 | FAIL 3.5/4/3.5 | 8a36c864 | 3526-3599 (primary 3.5, 15% 4, 2 s 3.5) |
| ai-RIVAL-107 | higher | FAIL 2.5/3.5/2.5 | FAIL 3.5/4.5/3.5 | 8a36c864 | 1462-1667 (primary 3.5, 15% 4.5, 2 s 3.5) |
| ai-RIVAL-88 | higher | FAIL 3/3.5/3 | pass 1.5/2/1.5 (once) | 8a36c864 |  |
| ai-RIVAL-100 | higher | FAIL 2.5/2.5/3.5 | pass 1.5/2/1.5 (once) | 8a36c864 |  |
| signaturedummy-PROTAGONIST | higher | over 3/3/3 | over 3/3/3 | 8a36c864 | 3403-3437 (primary 3) |
| ai-PROTAGONIST-4 | higher | over 3/3/2 | FAIL 3/4/3.5 | 8a36c864 | 2610-2661 (2 s 3.5); 2819-2906 (primary 3, 15% 4) |
| mash | higher | pass 1.5/1.5/1 | pass 1/1/0.5 | 8a36c864 |  |
| mashcity | higher | pass 1.5/1.5/0.5 | pass 1.5/1.5/0.5 | 8a36c864 |  |
| signature | higher | pass 1.5/2.5/2 | pass 2/2/1 | 8a36c864 |  |
| mashdummy-PROTAGONIST | higher | pass 2/2.5/2.5 | pass 2.5/2.5/1.5 | 8a36c864 |  |
| mashdummy-RIVAL | higher | pass 2.5/2.5/2 | FAIL 3/4/3.5 | 8a36c864 | 2339-2399 (15% 4, 2 s 3.5, primary 3); 2450-2489 (primary 3); 2583-2657 (primary 3) |
| launchai | higher | pass 2.5/2.5/2 | pass 2/2.5/2 | 8a36c864 |  |
| clashcity | higher | pass 1.5/1.5/2 | pass 2/2/2 | 8a36c864 |  |
| plumedesert | higher | pass 2.5/2.5/2.5 | FAIL 2.5/3.5/2.5 | 8a36c864 | 633-685 (15% 3.5) |
| plumevolc | higher | pass 2.5/2.5/2.5 | pass 2.5/2.5/2.5 | 8a36c864 |  |
| ai-43 | higher | pass 2/2/2 (once) | FAIL 3.5/4.5/2 | 8a36c864 | 1088-1160 (15% 4.5, primary 3.5) |
| ai-PROTAGONIST-74 | higher | pass 2.5/2.5/2.5 | over 3/3/3 | 8a36c864 | 2485-2527 (primary 3); 3010-3075 (primary 3) |
| ai-PROTAGONIST-49 | higher | pass 2/2.5/2 (once) | FAIL 2.5/2.5/4 | 8a36c864 | 275-342 (2 s 4) |
| ai-RIVAL-36 | higher | pass 2/3/1.5 (once) | pass 2.5/3/2.5 | 8a36c864 |  |

## What this says about G4

- All 42 clips are now read on one build. 19 pass, 20 fail, 3 sit over the gate by half a flash or so; no red anywhere. Last read (86d0af0cb): 15 / 24 / 3.
- In the 20 read here, 9 do not pass: ai-RIVAL-29, ai-RIVAL-107, signaturedummy-PROTAGONIST, ai-PROTAGONIST-4, mashdummy-RIVAL, plumedesert, ai-43, ai-PROTAGONIST-74, ai-PROTAGONIST-49.
- The passing clips read ONCE (the staged rule for computer-match clips whose primary is under 2.5, Legal 2026-10-30): ai-39, ai-7, ai-9, ai-RIVAL-88, ai-RIVAL-100.
- A pass or fail in an `ai-` clip says how that fight reads, not that the camera cause is fixed: 39 of 42 fights changed with the hovering start, and the pass count on this set moves with which fights the seeds produce. The scripted clips are the closer evidence, and the three that start the same are mixed: transform got worse (3.5 to 4), ring (four names) read the same, ring (three names) read lower (4.5 to 3.5) but its camera differs from tick 0, and all three still fail.

## Not run

- The release rule's extra seeds, second captures and the pattern read (RL-328) were not run.
- No cause was proved by switching it off, including the ground guess above.
- Stills of the over-limit stretches show characters, so they stay outside the repository.

## Method

- Web export of a clean tree at 8a36c8644 (import, build info, release export, each with its own temp folder). Page words `flashcap=1&planet=7&meteor=loud&tiles=1`, as the earlier reads.
- `tools/flash/run-pixels.mjs`, one clip at a time in each of two lanes, below normal priority, every launch with a time limit. Clips started 21:35 and ended 00:28 Pacific.
- Read once at 960x540 where the primary was under 2.5 (the staged rule); every other clip has four readings.
- Staging replay: headless Godot, 42 clips, exit 0, state and camera logged per tick on both builds, compared with small tolerances (about a unit for places, a few hundredths for camera zoom).
- Numbers per clip: `readings.json` beside this file.
