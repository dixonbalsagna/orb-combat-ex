# Camera's lead-room re-cut (docs/camera/pending/lead-room/, sha1 dc2cfc2b) on HEAD 3a3f3094c: flash and look gate

Rendering, 2026-12-17. **Verdict: the re-cut adds no flash failure over HEAD on any of the seven two-player Pile-On clips, in either mode, at either of Legal's sizes, and it passes the look gate. Every clip that fails or reads over the gate with the re-cut fails or reads the same on HEAD.**

## How it was read

- **Flash builds:** an archive of 3a3f3094c, imported, put in Orb's full state (`node tools/orb-state.mjs`: 29 keys of 26 rows, 0 wrong), exported twice: as it is (HEAD) and with `lead-room.patch` applied inside the scratch tree (re-cut).
- **Clips:** the seven `pileon-*-2p` clips of `tools/flash/sources.json`, all 1,500 ticks, each read in both modes (Reduce flashing on and off), at 960 × 540 and 1024 × 768, at full and half scale.
  - HEAD and the re-cut were taken back to back, one capture at a time, below normal priority, each after the machine was under 50% load.
  - All 56 captures ran at 8.5 to 10.9 frames a second, valid under RL-131.
- **Look gate:** `render/camera/tests/pile_calm_check.gd`'s together scene (seed 1004, the check's own pads) on main's data with `pileOnCalm` on, reduced, 1280 × 720, ticks 380 to 440 and 2,270 to 2,330.
  - This scene is not Orb's state, so the capture hook's Pile-On guard was skipped by a scratch page word in the scratch tree only.

## Flash: the general (primary) reading, full / half scale

The worst reading counts. PASS is 2.5 or less with no sensitivity reading over 3.

| Clip | Size | Mode | HEAD | Re-cut |
| :-- | :-- | :-- | :-- | :-- |
| scatter | 960 | reduced | 2.5 / 2 | 2 / 2 |
| scatter | 960 | normal | 4 / 5, FAIL | 2.5 / 4, FAIL |
| scatter | 1024 | reduced | 2 / 3, OVER GATE | 2 / 3, OVER GATE |
| scatter | 1024 | normal | 4 / 4, FAIL | 3.5 / 4, FAIL |
| sky | both | both | 0.5 / 0.5 | 0.5 / 0.5 |
| town | 960 | reduced | 1 / 1 | 1.5 / 1 |
| town | 960 | normal | 1 / 1 | 1 / 1 (area 1.5 at half) |
| town | 1024 | reduced | 1 / 2 (area 2 / 2) | 1 / 1.5 |
| town | 1024 | normal | 1 / 2 (area 2 / 2) | 1 / 1.5 |
| noon | 960 | reduced | 2 / 1 | 2 / 1 |
| noon | 960 | normal | 1 / 1 | 2 / 1 |
| noon | 1024 | reduced | 1 / 1 | 1.5 / 1.5 |
| noon | 1024 | normal | 1 / 1 (area 2 at full) | 1 / 1.5 |
| towers | 960 | reduced | 1 / 1 | 1 / 0.5 |
| towers | 960 | normal | 1 / 0.5 | 1.5 / 0.5 |
| towers | 1024 | reduced | 1 / 1 | 1 / 1 (area 2 / 2) |
| towers | 1024 | normal | 1 / 1 | 2 / 1 (area 2 / 2) |
| town2 | 960 | reduced | 1 / 1 | 1 / 1 |
| town2 | 960 | normal | 1 / 1 | 1 / 1 |
| town2 | 1024 | reduced | 1 / 1 | 1.5 / 1.5 |
| town2 | 1024 | normal | 1 / 1.5 | 1.5 / 1.5 |
| apart | 960 | reduced | 3 / 2, OVER GATE | 3 / 2, OVER GATE |
| apart | 960 | normal | 2.5 / 2.5 | 2.5 / 2.5 |
| apart | 1024 | reduced | 2 / 3, FAIL (area 4 at half) | 2 / 3, FAIL (area 4 at half) |
| apart | 1024 | normal | 3 / 1.5, OVER GATE | 3 / 1.5, OVER GATE |

- **Better with the re-cut:** scatter normal at 960 (full 4 to 2.5, half 5 to 4) and at 1024 (full 4 to 3.5), scatter reduced at 960 (full 2.5 to 2), town at 1024 (half 2 to 1.5).
- **Higher with the re-cut, all still passing:** by 0.5 on town, noon and town2, and by 1 on towers at 1024 (normal full 1 to 2; area 1 to 2 in both modes). The highest is 2.
  - The events are HEAD's, shifted a tick or two (the camera's pace moves the picture slightly), so a few pairs fall into the same second. No new kind of change appears. For example, towers at 1024 normal: HEAD's 701 (−1.91 of the threshold) becomes 693 and 700 (−1.05, −1.85), and HEAD's 806 and 816 become 810.
  - One sensitivity reading went up: scatter normal at 960 full, 2 s memory 1 to 4. It fails on HEAD by more (primary 4 and 5).
- **What fails on both alike (not the re-cut's):** scatter normal, scatter reduced at 1024 half (3), apart reduced (3 at 960 full; FAIL at 1024 half, area 4), apart normal at 1024 (3). sources.json already marks apart in both modes and scatter normal as Camera's fails. Scatter reduced is marked pass ("1.5 at both sizes, 2.5 at half scale"), so its 3 at 1024 half on HEAD is a slip, Camera's to chase.
- **Marks that may be stale:** in Orb's state at Legal's sizes, HEAD's town, noon, towers and town2 read 2 or under in reduced mode. sources.json marks them fail (reads of 3.5 to 5 at 1280 × 720, taken before 2026-12-17).

## Look gate: PASS

Stills and GIFs are in `docs/rendering/img/lead-room-recut/` (git-ignored: fighters). HEAD is on the left (`3a3f309`), the re-cut on the right (`dc2cfc2`).

| Tick | HEAD: the pair across 1,280 px | Re-cut |
| --: | :-- | :-- |
| 410 (`lead-recut-a-t00030.png`) | 60 to 165 px, at the left edge | 375 to 480 px |
| 420 (`lead-recut-a-t00040.png`) | 385 to 510 px | 500 to 625 px |
| 2,300 (`lead-recut-b-t00030.png`) | 1,090 to 1,180 px, near the right edge | 810 to 895 px |
| 2,305 (`lead-recut-b-t00035.png`) | 945 to 1,025 px | 735 to 815 px |

- The halves differ in every frame of both windows (up to 358,000 px).
- With the re-cut, the pair stays nearer the middle. In the GIFs the catch-up is an eased move: no cut, no jerk, nothing over the fighters. Nothing looks worse.
- The first lead-room (sha1 1e83c9a4, `docs/rendering/runs/a9b9c8b84/lead-room/`) added a dark sweep at tick 82 of scatter that tipped it to 3. On this read, scatter reduced at 960 reads 2 with the re-cut against HEAD's 2.5.
