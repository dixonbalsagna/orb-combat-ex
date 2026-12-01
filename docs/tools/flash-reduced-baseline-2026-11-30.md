# Flash baseline, Reduce flashing on, 2026-11-30 (G4)

The values that later picture changes are measured against. Build: main at 81c44e52 (holds 1fdda0f9). It does **not** hold the cap or near-sink changes that land after it.

## Result

- 22 full clips, Reduce flashing on: **4 PASS, 18 FAIL**.
- Of the 18: 12 have a count over 3; 5 fail only because the primary is 3 (nothing over 3); 1 fails on red (the four-name ring).
- PASS: signature, clash, collapse, ring with three names. signature and clash sit on the line (primary 2.5).
- The most common cause is still the picture moving over high-contrast scenery.

## How it was read

- The 18 clips that were FAIL or OVER GATE with Reduce flashing on in [the cause table](flash-cause-table-2026-11-29.md), the four-name and three-name rings among them, plus the four other reduced clips of the nightly ten (signature, clash, collapse, clash-night; rushcity is in both).
- Each clip in full, at two picture sizes and two scales; the worst of the four readings counts. Hardware rendering on Orb's PC.
- Page words `?flashcap=1&planet=7&meteor=loud&tiles=1`. Reduce flashing was set by the capture hook and read back as on in every clip.
- One capture at a time, below normal priority, started only when no other session's capture was running. None was void: 8 to 14 frames a second (the floor is 1).
- The first clip (signaturedummy RIVAL) overlapped another session's timed runs. It read 14.6 frames a second at the first size and 9.0 at the second.
- Pass line (Legal, RL-318): primary at most 2.5, lower-area and two-second memory at most 3 each, no red; plus the release check's margin rules. One verdict only.
- Second, independent captures: signature, clash and the four-name ring. All three read the same as the first on every count. No other clip read within the limits with a primary over 2.

## Table

All clips are the `-reduced` ones. Numbers are general flashes a second: **primary / 15% lower area / 2 s memory**. Red is 0 except where shown. No clip had a dip. Ticks are 60 a second.

| clip | read | verdict | worst second | kind | cause table |
|---|---|---|---|---|---|
| signature | 2.5/2.5/1.5 | PASS | 65-107 | not looked at | passed |
| clash | 2.5/2.5/2.5 | PASS | 1455-1495 | not looked at | not listed |
| collapse | 1.5/1.5/1.5 | PASS | 63-98 | not looked at | not listed |
| ring, three names | 2/2/2 | PASS | 3061-3107 | not looked at | 2/2/2 (8d4c668c) |
| ring, four names | 2.5/3/2, red 0.5 | FAIL (red) | 2585-2642; red at 1221 | M; red M | 3/3/2.5, red 0.5 (8d4c668c) |
| clash-night | 3/3/2 | FAIL | 703-759 | M | not listed |
| plumeice | 3/3/1 | FAIL | 955-1003 | M + P | 4/4/1 to 2 |
| plumevolc | 3/3/2 | FAIL | 638-688 | M | 4/4/1 to 2 |
| transform | 3/3/1.5 | FAIL | 258-299 | P + M | 3/4/1.5 |
| ai-106 | 3/3/2 | FAIL | 3540-3579 | M | 3/3 |
| signaturedummy PROTAGONIST | 3/3.5/3 | FAIL | 1907-1947 | M + P | 3/3.5/3 |
| ai-RIVAL-100 | 3/3.5/3 | FAIL | 2889-2932 | M | 3.5/4/3 |
| ai-PROTAGONIST-74 | 3/4.5/3 | FAIL | 1567-1600 | P + M | 3/3 |
| signaturedummy RIVAL | 3.5/3.5/3.5 | FAIL | 4987-5021 | M + L + P | 3.5/4/3.5 |
| ai-7 | 3.5/3.5/2.5 | FAIL | 2003-2059 | M | 3.5/3.5/2.5 |
| ai-RIVAL-36 | 3.5/4/3 | FAIL | 1922-1979 | P + L + M | 3.5/4/3.5 |
| rushcity | 4/4/3.5 | FAIL | 323-368 | M | 4/4/3.5 |
| ai-9 | 4/4/3 | FAIL | 1575-1632 | M + L | 3/3 |
| ai-104 | 4.5/4.5/3.5 | FAIL | 3550-3595 | M | 4.5/4.5/3.5 |
| ai-RIVAL-107 | 4.5/4.5/4 | FAIL | 783-841 | M | 4/4 to 4.5/4 |
| ai-PROTAGONIST-100 | 5/5/4 | FAIL | 2761-2815 | M | 5/5/4 |
| ai-39 | 5/5/3 | FAIL | 2553-2585 | M + P | 3/3 |

Kind codes, as in the cause table: **M** the picture moving over high-contrast scenery (camera follow, pan or shake, often in split panes); **P** split screen or cut-in panel opening or closing; **L** light effect (beam band, blast). The cause table's "cause table" column is d9e42ccf unless marked.

## Other seconds over the line

Each of the four readings names only its own worst second. These are the ones besides the table's that were over; there may be more. They were not looked at.

| clip | also over at tick |
|---|---|
| signaturedummy RIVAL | 1135 |
| signaturedummy PROTAGONIST | 1135 |
| rushcity | 415, 761, 1000 |
| ai-104 | 2360 |
| ai-RIVAL-107 | 3009 |
| ai-7 | 1985 |
| ai-RIVAL-36 | 77 |
| ai-9 | 1850 |
| ai-PROTAGONIST-74 | 1649 |

## Against the cause table

- **Higher now:** ai-39 (primary 3 to 5), ai-9 (3 to 4), ai-PROTAGONIST-74 (lower-area 3 to 4.5). ai-39 and ai-PROTAGONIST-74 are at the moment the cause table names; ai-9's worst second is one the table named only for the normal clip. ai-39 reads 5 only at 1024x768; 960x540 reads 3.
- **Lower now:** plumeice and plumevolc (primary 4 to 3), transform (lower-area 4 to 3), ai-RIVAL-100 (primary 3.5 to 3), the four-name ring (primary 3 to 2.5), signaturedummy RIVAL (lower-area 4 to 3.5), ai-RIVAL-36 (two-second 3.5 to 3).
- No change is tied to a commit here. The sim and the picture both changed between the two builds.
- Readings that differ by more than 1.0 across their three counts (sensitive under the margin rules): plumeice, transform, ai-39, ai-PROTAGONIST-74. All four fail already.

## Not proven

- Reduce flashing was set by the capture hook, not by a build that locks it on.
- Whether the headless run agrees with these captures was not checked.
- The kinds come from up to four changes of each worst second, from pictures. Passing clips and the second table's ticks were not looked at.
- The four failing clips marked sensitive were not re-captured at another seed.
- The nightly's recorded values are runner readings of short windows and are not compared here.
