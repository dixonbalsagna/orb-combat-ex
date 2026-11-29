# Flash cause table, 2026-11-29

For Camera, Rendering and VFX, routed by the EP. Main at d9e42ccf, read 2026-11-29 00:52 to 05:43. The ring scenes were read again on 8d4c668c, which has Camera's zip framing (96a0a52c).

## Result

- The 40 clips that did not pass the earlier full set were read again on d9e42ccf: **23 FAIL, 9 OVER GATE, 8 PASS** (full set: 28 FAIL, 12 OVER GATE). The full set was read on 622f7c09 plus the full-screen change (landed as 56de8b10).
- The other 44 clips passed the full set and were **not** read again.
- The most common cause left is the picture moving over high-contrast scenery, not an effect.
- Normal and Reduce flashing read the same, or nearly, on most pairs.
- VFX's wall-line fix holds: signaturedummy went from 18.5 to 20 down to 3 to 4, signaturecity from 10 to 3.
- Camera's zip framing took the four-name ring from 6 to 2.5 (normal) and 3 (reduced).

## How to read the table

- Numbers are general flashes a second, worst of the readings (two picture sizes, two scales): **primary / 15% lower area / 2 s memory**.
- PASS is primary 2.5 or below with no sensitivity run over 3. OVER GATE is primary above 2.5. FAIL is any run over 3.
- Red is 0.5 in the four-name ring and 0 everywhere else. No clip had a dip.
- Frames are the clip's tick numbers, 60 a second. Clip names are the scenes in tools/flash/sources.json.

Cause codes, from pictures unless marked "(log)":

| code | meaning | for |
|---|---|---|
| M | the picture moving over high-contrast scenery (window grids, building edges, pale ground against night sky): camera follow, pan or shake, often in split panes | Camera first; Rendering for scenery contrast (a look change, so it takes the look gate) |
| P | split screen or cut-in panel opening or closing | Camera, and the cut-in panel's owner |
| L | light effect (beam band, blast burst), usually together with M | VFX |
| J | the view jumping between two places | Camera |
| (log) | not looked at in pictures; classed from what the headless run logged in those ticks | |

## FAIL (23)

| clip | d9e42ccf | full set | over-limit frames and cause |
|---|---|---|---|
| ring, four names, normal and reduced | 6/6/5, red 0.5 | 6/6/5 | 899-983 J (zip attacks; fighters off screen, building faces swapping). Fixed in part on 8d4c668c, see below |
| ai-104 normal and reduced | 4.5/4.5/3.5 | 4.5/6/4 to 4.5 | 2360-2408 split opens (log); 2927-3020 M (shake over a window grid in a close brawl); 3508-3598 M (split pane pan, blast shots) |
| ai-PROTAGONIST-100 reduced | 5/5/4 | 6/6/3.5 | 1996-2057 split opens (log; the same moment was seen in the normal clip); 2745-2815 split opens (log) |
| ai-PROTAGONIST-100 normal | 3/3.5/4 | 3/3.5/3 | 1998-2046 P then M; 2839-2888 (2 s run only) L + P (beam band and cut-in panel) |
| rushcity normal and reduced | 4/4/3.5 | 3.5/4/3 to 4 | 323-368, 415-490, 707-762 split pane (log); 574-603 and (lower-area run) 804-864 M (pan after a launched body); 1205-1263 blast shot (log); stricter runs also 410-474 or 1242-1301 (log) |
| ai-RIVAL-107 normal and reduced | 4/4 to 4.5/4 | 4/4 to 4.5/4 | 2970-3084 M (pan past houses), a slam into a building, split opens |
| plumeice reduced, plumevolc reduced | 4/4/1 to 2 | 2 to 3/4/1 to 2 | 638-692 M (camera shake on a building slam, ground deforming) |
| plumedesert normal | 3/5/1 | 3/3/1 (over gate) | the same moment, M |
| signaturedummy RIVAL normal | 4/5/3.5 | 20/20/20 | 3786-3879, 4722-4784, 4959-5015: beams in the city (L), shake over building edges (M), split opens (P) |
| signaturedummy RIVAL reduced | 3.5/4/3.5 | 20/19.5/20 | 1135-1192, 2444-2502, 4987-5022: the same kinds |
| signaturedummy PROTAGONIST reduced | 3/3.5/3 | 18.5/21/17.5 | 1135-1165: the same kinds |
| ai-9 normal | 3.5/5/3 | 4.5/4.5/3 | 1539-1604 M (shake over a window facade in a beam clash) + L (the final burst) |
| ai-7 reduced | 3.5/3.5/2.5 | 3/3/2 (over gate) | 1985-2059 M |
| ai-RIVAL-100 reduced | 3.5/4/3 | 4.5/5/4.5 | 1577-1621 launch and tier up (log); 2887-2929 beam hit in rubble, M or L, unclear |
| ai-RIVAL-36 reduced | 3.5/4/3.5 | 3.5/3.5/3 | 77-168 M (shake over house fronts) + P (cut-in panel); 1922-1987 L (beam ends) + M, buildings falling |
| signaturecity normal | 3/3.5/3 | 10/11/6 | 1183-1237 M + L (beam, towers moving), split opens |
| transform normal | 2/3.5/1.5 | 2.5/5/1.5 | 374-431 (lower-area run only) M (split pane pan past houses) |
| transform reduced | 3/4/1.5 | 3/4/1.5 | 266-301 tier up, split opens (log) |

## OVER GATE (9), all primary 3 and lower area 3

| clip | frames and cause |
|---|---|
| ai-106 normal and reduced | 3540-3579 M |
| ai-9 reduced | 607-638 M (close pan past a tower face); 1850-1940 M |
| ai-39 reduced | 2544-2586 M + P (cut-in panel) |
| ai-PROTAGONIST-74 reduced | 1573-1601 split opens (log) |
| clash normal | 1454-1498 P + M |
| plumeice normal | 638-676 M |
| ring, three names, reduced | 2994-3044 P (inset panel) + M |
| signaturedummy PROTAGONIST normal | 1228-1268 beams in the city, split |

## PASS now (8), with the full set's verdict

- Was FAIL: ai-RIVAL-15 normal and reduced, ai-RIVAL-36 normal, signaturecity reduced.
- Was OVER GATE: ai-RIVAL-88 normal, ai-PROTAGONIST-74 normal, blastdummy RIVAL normal, signature reduced.

## Ring scenes on 8d4c668c (with 96a0a52c)

| clip | 8d4c668c | before |
|---|---|---|
| ring, four names, normal | PASS 2.5/2.5/2.5, red 0.5 | FAIL 6/6/5 (d9e42ccf) |
| ring, four names, reduced | OVER GATE 3/3/2.5, red 0.5; 1752-1814 M + L (beam) with a cut-in panel | FAIL 6/6/5 (d9e42ccf) |
| ring, three names, normal | PASS 2/2.5/2 | PASS (full set; not read on d9e42ccf) |
| ring, three names, reduced | PASS 2/2/2 | OVER GATE 3/3/3 (d9e42ccf) |

## Not proven

- **Newer commits are in none of this.** f13134c8 (Camera: joins and splits) may have moved the P cases and the split-pane M cases. a6d89a8f changes the sim, so the AI matches will differ. e5e4b881 and 77287146 change the picture.
- **Coverage of the causes.** There are about 55 over-limit stretches. On d9e42ccf, 21 of them outside the four-name ring and signaturedummy were looked at in pictures, and the moving picture was part of 19. Ten of those 21 were judged from one change only. The stretches marked "(log)" were not looked at.
- **The headless run disagrees with the capture** on most of these clips: 84% to 97% of ticks, under the 98% bar, with only a few reaching it. The headless counter cannot stand in for these clips, and the "(log)" classes are approximate. The cause of the drift has not been looked for.
- Why Reduce flashing reads higher than normal on ai-PROTAGONIST-100 and plumeice is not known.
