# The 42 locked-mode clips, read on 86d0af0cb (2026-12-08)

Sprint A2 job 3. Reduce flashing on (RL-358). Compared with the last read, on d493a7f1 (committed 6e88d660). No shipped code changed.

## Result

| | d493a7f1 | 86d0af0cb |
| :--- | :--- | :--- |
| Pass | 24 | 15 |
| Fail (over 3 anywhere) | 14 | 24 |
| Over the gate only | 4 | 3 |

**G4 is red.** 28 clips changed state: 16 pass to FAIL, 5 FAIL to pass, 3 over to pass, 2 FAIL to over, 1 pass to over, 1 over to FAIL. Red flashes: none in any clip.
The 20 computer-match clips: 6 pass, 13 fail, 1 over (before: 11 pass, 8 fail, 1 over).

## This is not a like-for-like comparison

Both builds were replayed headless with the same 42 stagings, logging fighters and camera every 6 ticks. 41 clips differ from tick 0 in both the fight and the view. `transform` alone keeps the same fight, to tick 696, with a wider view.

So a change of state here is a different fight being read, not a proven regression or fix. The "Why" column says what counts on the new build, judged from stills of the worst stretch; no cause was proved by switching it off.

Column "Scene":

- **moved** (7): the city scenes, now staged at a different place on the planet (the tallest tower moved). These include `collapse` and the signature city and dummy scenes.
- **higher** (31): same place along the planet, fighters starting much higher (the hover opening). `signature` is one of these.
- **same** (4): same place and start (within 200 units).

## The one like-for-like stretch

`transform`, ticks 256 to 307, has the same fight on both builds. It reads primary 3 with the wider view, where it read 3.5 and 5 at 15% lower before. Still over the line.

## Every clip

Counts are primary / 15% lower / 2 s memory, worst of the readings. Pass line (RL-318): primary at most 2.5, both others at most 3, no red.

| Clip (all `-reduced`) | Scene | d493a7f1 | 86d0af0cb | Why it changed state | Over the line now (ticks) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| clash | higher | pass 2.5/2.5/2.5 | FAIL 3.5/4/3 | match; now camera: follows the pair as it closes over faceted rock, the split closing (same in clash-night) | 627-681 (primary 3, 15% 4); 792-846 (primary 3.5, 15% 3.5) |
| rushcity | moved | pass 2/2/1 | FAIL 4/5/4 | match; now camera: chases a fast fighter past pale and lit buildings | 186-236 (primary 4, 15% 4, 2 s 4); 420-502 (15% 3.5); 1288-1351 (primary 4, 15% 5) |
| transform | same | FAIL 3.5/5/2 | FAIL 3.5/3.5/3.5 |  | 256-307 (primary 3); 1240-1297 (15% 3.5, primary 3.5, 2 s 3.5) |
| collapse | moved | FAIL 3/4/4 | FAIL 3/3.5/2.5 |  | 333-396 (15% 3.5, primary 3) |
| ring, three names | higher | FAIL 3/3.5/3 | FAIL 4.5/4.5/4.5 |  | 2788-2866 (primary 4.5, 15% 4.5, 2 s 4.5); 3152-3211 (primary 3) |
| ring, four names | higher | pass 2.5/3/2.5 red 0.5 | FAIL 2.5/3.5/2 | match; now camera: drifts with five bodies across a big pale slope (15% count only) | 2728-2793 (15% 3.5) |
| signaturedummy-RIVAL | moved | FAIL 3.5/4/3.5 | FAIL 3/4/3 |  | 1322-1378 (15% 3.5); 3394-3443 (15% 4, primary 3) |
| blastdummy-PROTAGONIST | higher | pass 2.5/3/2 | FAIL 3/4/1.5 | match; now camera and effect: the picture steps back and forth over rock while blast rings pulse | 1207-1249 (primary 3, 15% 4) |
| blastdummy-RIVAL | higher | pass 2/2/2 | FAIL 3/3/3.5 | match; now camera and effect: camera and split pan over a snow ridge as blasts land | 97-192 (primary 3, 2 s 3.5); 1021-1048 (primary 3) |
| plumeice | same | over 3/3/1.5 | FAIL 2.5/3.5/2.5 | match; now camera: eases out over snow-capped trees and a crater rim | 201-258 (15% 3.5); 633-685 (15% 3.5) |
| ai-4 | higher | pass 1.5/2.5/1 | FAIL 4.5/5/5.5 | match; now camera and effect: a beam, then the camera sweeps after the struck fighter past a ridge and towers | 1757-1921 (primary 4.5, 15% 5, 2 s 5.5) |
| ai-39 | higher | pass 1.5/2/1.5 | FAIL 5.5/5/5.5 | match; now camera: follows a knocked-away fighter past towers and a hill crest | 3216-3262 (primary 5.5, 2 s 5.5, 15% 5) |
| ai-104 | higher | pass 2.5/2.5/2.5 | FAIL 5/5/4 | match; now camera: two panes and a swinging divider over a steep rocky town | 723-819 (primary 3, 15% 3.5); 3180-3425 (15% 5, primary 5, 2 s 4) |
| ai-106 | higher | pass 2/2/2 | FAIL 3/4/2.5 | match; now camera and effect: beam-hit blooms, then the jump to the beam running past a tower | 3033-3065 (primary 3, 15% 4); 3334-3399 (primary 3) |
| ai-PROTAGONIST-98 | higher | pass 2/2/2 | FAIL 4/4.5/4.5 | match; now camera: both panes follow over banded dark ridges | 1437-1512 (15% 4.5, 2 s 4.5, primary 4) |
| ai-PROTAGONIST-100 | higher | pass 2/2/1.5 | FAIL 5.5/6.5/5.5 | match; now camera and effect: the beam cut-in panel closes while the camera sweeps rock | 1631-1705 (15% 4, 2 s 4, primary 4); 2568-2613 (primary 5.5, 15% 6.5, 2 s 5.5); 2755-2798 (primary 3) |
| ai-PROTAGONIST-8 | higher | pass 2/2/2 | FAIL 4/4/3 | match; now camera: both panes pan along jagged ridges | 497-552 (15% 4, primary 4) |
| ai-PROTAGONIST-13 | higher | FAIL 3.5/3.5/4.5 | FAIL 2.5/4/2.5 |  | 2371-2419 (15% 4) |
| ai-RIVAL-15 | higher | pass 2/2/2 | FAIL 5/5/5 | match; now camera: both panes track along a banded rocky slope | 2564-2691 (15% 5, primary 5, 2 s 5) |
| ai-RIVAL-29 | higher | pass 1.5/1.5/1.5 | FAIL 3/4/3 | match; now camera: follows a knocked-down fighter along a rock face | 1640-1659 (15% 4, primary 3); 3269-3324 (15% 3.5) |
| ai-RIVAL-107 | higher | FAIL 3.5/4/3 | FAIL 2.5/3.5/2.5 |  | 1521-1578 (15% 3.5) |
| ai-RIVAL-88 | higher | pass 1.5/2.5/1.5 | FAIL 3/3.5/3 | match; now camera: follows one flying fighter past pale towers | 1032-1091 (primary 3); 2406-2492 (15% 3.5, primary 3) |
| ai-RIVAL-100 | higher | pass 2/2/1.5 | FAIL 2.5/2.5/3.5 | match; now camera: eases back and forth over a crater rim during a melee | 3361-3403 (2 s 3.5) |
| clash-night | higher | FAIL 2.5/3.5/2.5 | FAIL 3.5/4/3 |  | 627-681 (primary 3, 15% 4); 792-846 (primary 3.5, 15% 3.5) |
| signaturecity | moved | pass 2/2/2.5 | over 3/3/3 | match; now camera and effect: a beam hit with the cut-in panel, blooms and the split opening | 1364-1394 (primary 3) |
| signaturedummy-PROTAGONIST | moved | FAIL 3.5/4/3.5 | over 3/3/3 | match; now camera: a split pane pans past lit houses at the shore | 3403-3442 (primary 3) |
| ai-PROTAGONIST-4 | higher | FAIL 3/4/3 | over 3/3/2 | match; now camera: drifts over a pale ridge as the pair closes | 742-801 (primary 3) |
| mash | higher | pass 1.5/1.5/0.5 | pass 1.5/1.5/1 |  |  |
| mashcity | moved | pass 1/1/0.5 | pass 1.5/1.5/0.5 |  |  |
| signature | higher | pass 2.5/2.5/1 | pass 1.5/2.5/2 |  |  |
| mashdummy-PROTAGONIST | higher | pass 2/2/1 | pass 2/2.5/2.5 |  |  |
| mashdummy-RIVAL | higher | pass 2/3/2 | pass 2.5/2.5/2 |  |  |
| launchai | higher | pass 2.5/2.5/1 | pass 2.5/2.5/2 |  |  |
| clashcity | moved | pass 1/2/0.5 | pass 1.5/1.5/2 |  |  |
| plumedesert | same | over 3/3/1.5 | pass 2.5/2.5/2.5 | match: same scripted moves, but the ground and the view differ, and its old stretches no longer count |  |
| plumevolc | same | over 3/3/1.5 | pass 2.5/2.5/2.5 | match: same scripted moves, but the ground and the view differ, and its old stretches no longer count |  |
| ai-7 | higher | FAIL 3.5/4.5/3 | pass 2/2/2 (once) | match: a different fight; its old stretches are not in it |  |
| ai-9 | higher | FAIL 4.5/4.5/3.5 | pass 1.5/1.5/1 (once) | match: a different fight; its old stretches are not in it |  |
| ai-43 | higher | FAIL 4.5/4.5/4 | pass 2/2/2 (once) | match: a different fight; its old stretches are not in it |  |
| ai-PROTAGONIST-74 | higher | FAIL 5.5/5.5/5.5 | pass 2.5/2.5/2.5 | match: a different fight; its old stretches are not in it |  |
| ai-PROTAGONIST-49 | higher | over 3/2.5/3 | pass 2/2.5/2 (once) | match: a different fight; its old stretches are not in it |  |
| ai-RIVAL-36 | higher | FAIL 3.5/4.5/3.5 | pass 2/3/1.5 (once) | match: a different fight; its old stretches are not in it |  |

## What this says about G4

- Of the 20 clips that changed into a non-passing state, 14 count camera motion over high-contrast scenery alone and 6 count camera motion with beam or blast effects. None is an effect alone.
- The scenery in the new stills is mostly faceted rock, ridges and snow, where the earlier reads named towers and lit windows. A contrast fix aimed only at buildings would not reach these.
- Pass counts on this set have gone 15, 24, 15 across the last three reads with no fix aimed at them. The count follows which fights the seeds produce, so one good read would not show a build is safe; the camera-motion cause has to be fixed (Camera, Rendering).
- None of the 42 plays the match entrance: the capture hook starts every match with no intro (`render/tools/flash_capture.gd`).

## Method

- Web export of a clean tree at 86d0af0cb. Page words `flashcap=1&planet=7&meteor=loud&tiles=1`, as the last read.
- `tools/flash/run-pixels.mjs`, one clip at a time in each of two lanes, through the guarded browser launcher, below normal priority, each clip with a time limit.
- Read once at 960x540 because the primary was under 2.5 (the staged rule for computer-match clips, Legal 2026-10-30): ai-7, ai-9, ai-43, ai-PROTAGONIST-49, ai-RIVAL-36. Every other clip has four readings.
- Stills of the over-limit stretches show characters, so they are kept outside the repository. For `transform`, `collapse` and `ai-PROTAGONIST-13` no still was kept; none of the three changed state.
- The release rule's extra seeds, second captures, sensitive re-captures and the pattern read (RL-328) were not run.
- Numbers per clip: `readings.json` beside this file.
