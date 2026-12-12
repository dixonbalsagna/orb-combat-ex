# Pile-On re-time: Rendering's ground-line fix and Pile-On flight (2026-12-12)

Question (EP brief): how much of the two-player brawl drop does c404cde05 ("the ground line keeps what it has read") remove, what does the new Pile-On flight row cost, and is Orb's next build better or worse than the one he has?

## Method

- Planet 7, first Pile-On match, release exports run **headless** through `tools/godot-run.sh`, isolated data folder, one program at a time, 120 s (fly) or 180 s (brawl) per run, two valid repetitions per scene, quiet PC (load 0 to 6% before and after, no other Godot program; every one of the 24 runs valid, none repeated). Same pads, scenes and reader as `docs/perf/runs/e3e708949/pile-on-feel/`.
- Three builds:
  - **A0** = a959d9817 (before the fix), every trial row on except `fall_flight` (19 rows). This is Orb's build as played.
  - **A1** = c404cde05 (the fix), same 19 rows. A0 against A1 is the fix alone.
  - **A2** = c404cde05, all 20 rows including `fall_flight` (Pile-On flight on, up to nine fighter slots). A1 against A2 is flight.
- Scenes: `fly-1p`, `fly-2p` (the chase pad), `brawl-1p`, `brawl-2p` (Netcode's brawler bot).
- A1 and A2 stay at c404cde05 on purpose. main has since moved by one literal in `sim/world/store.gd` (a pad rounded up by under a millionth, for the parity lint); it cannot change a timing. The Medium lane gap (113 to 125) is not in A2 either.

## Limits

- Headless runs measure the **CPU side only**. The graphics card's share cannot be measured here, and nothing below says how Orb's PC or any other PC will run (ADR 0013: no minimum spec exists yet).
- Times are ms a frame on this PC, in headless runs, so they sit above the full-effects budget table in `docs/perf/budgets.md`; read them against each other, not against that table.
- **The bots play a different fight with flight on** (A2 has about one more body alive on average: 1p 4.0 against 3.4, 2p 5.5 against 4.5, and more roof contacts). So A1 against A2 is flight plus the busier fight it brings, not a pure cost.
- The 1p brawl runs each have a worst frame of 84 to 135 ms (A0 135, A1 129, A2 84). The first timing found isolated one-frame stalls like these with no cost of their own; I did not look into these, so they are unexplained. They show only in `worst`, not in p99.

## Results (share of frames over 16.7 ms, median, p95, p99, ms)

| scene | A0 (Orb's build) | A1 (fix) | A2 (fix + flight) |
|---|---|---|---|
| fly-1p | 0.09% / 9.88 / 10.93 / 11.74 | 0.07% / 9.83 / 10.80 / 11.40 | 0.03% / 10.33 / 11.28 / 11.79 |
| fly-2p | 0.12% / 12.24 / 13.37 / 14.02 | 0.00% / 12.04 / 13.06 / 13.49 | 0.01% / 12.51 / 13.53 / 13.93 |
| brawl-1p | 5.28% / 9.22 / 16.89 / 21.99 | 0.59% / 7.90 / 12.50 / 15.71 | 0.94% / 8.78 / 12.72 / 16.43 |
| brawl-2p | 65.49% / 19.78 / 35.81 / 42.14 | 2.60% / 11.45 / 15.78 / 19.70 | 16.23% / 13.62 / 19.68 / 25.88 |

Tables: `compare.txt` (the three pairings), `scenes-summary.txt` (every part, roof windows), `runs.txt` (run validity). Raw per-frame files are kept outside the repo.

### 1. The fix (A0 against A1)

- brawl-2p: over 16.7 ms from 65.5% to 2.6%; median 19.8 to 11.5; p95 35.8 to 15.8; p99 42.1 to 19.7. Mean `f_view` 16.7 to 7.7 ms; the ground profile re-read (`g_profile`) fell from 7.85 to 0.33 ms a frame (over 1 ms on 81% of frames to 5.4%), so the frame hook still measures it after the move.
- brawl-1p: over 16.7 ms from 5.3% to 0.6%; p95 16.9 to 12.5; p99 22.0 to 15.7; `g_profile` 0.81 to 0.09.
- The chase scenes were already clean and stay so (a few hundredths of a percent either side).

### 2. What flight costs (A1 against A2)

- fly scenes: median +0.5 ms, nothing over budget (0.0% over 16.7). 2p brawl: median +2.2 ms, over 16.7 ms from 2.6% to 16.2%, p99 19.7 to 25.9. 1p brawl: median +0.9 ms, 0.6% to 0.9% over.
- Which part pays, mean ms a frame in the 2p brawl: fighters drawn `v_fighters` +0.68 (2.46 to 3.14), ground `v_tiles` +0.53 (3.27 to 3.80, mostly `g_keepoff` +0.33), the sim step +0.35 (1.14 to 1.49), the effects event handling +0.10, the drained work +0.18. The whole view side (`f_view`) is +1.46; with the sim, drained work and effects that is about +2.1, in line with the +2.2 median. In the 1p brawl the same parts move by +0.1 to +0.2 each (sim +0.22, fighters +0.12, ground +0.18).
- So the cost is spread across drawing the extra bodies and the sim for them; no single new hot spot.

### 3. Orb's next build (A2) against the one he has (A0), one sentence a scene

- fly-1p: the same, a fraction of a millisecond slower at the median (10.3 against 9.9) and just as clean.
- fly-2p: the same (12.5 against 12.2 median) and just as clean.
- brawl-1p: better: 5.3% of frames over 16.7 ms down to 0.9%, p99 22.0 to 16.4.
- brawl-2p: much better but not clean: 65.5% of frames over 16.7 ms down to 16.2%, p95 35.8 to 19.7, p99 42.1 to 25.9.

### 4. The largest remaining cost in two-player brawls (A2)

Mean 9.11 ms a frame of the view side, of the 13.6 ms median frame: ground tiles `v_tiles` 3.80 (fill `g_fill` 1.98, keep-off `g_keepoff` 0.91, profile 0.36) and fighters drawn `v_fighters` 3.14 for 5.5 bodies (the 1p brawl draws 4.0 bodies for 1.35, so two players' bodies cost more each). The ground is the largest single piece. Owner: Rendering. Proposed fix (not tested): the ground fill is already time-sliced, so give the 2p brawl's `g_fill` a smaller slice per frame while a fight is on, or skip the fill for tiles outside both players' view; ask Rendering to check which of the two the frame hook shows spending the time before choosing. The worst single frame in A2's 2p brawl is 59 ms (A1 36.6); the worst roof-window frame there is 31 ms, with a 12 ms sim step and 14 ms of view side. I did not break the 59 ms frame down.

## Correction, 2026-12-12: these runs used a 64 by 64 screen

The headless display is 64 by 64 unless a size is set, and all 24 runs used it. The figures above stay as measured, but **they are not what a 1280 by 720 player gets**. One run of main before the two ground and shadow patches (7f6ee8df1, 2p brawl, Orb's full state) at each size, compared up to the same match tick (the same fight: 21 houses down and 25 roof contacts in both), shows the ground doing different work:

| up to match tick 12484 | 1280 by 720 | 64 by 64 |
|---|---|---|
| ground tiles drawn a frame (same-tick frames) | 32.0 | 36.1 |
| ground profile reads | 8,436 | 11,925 |
| tiles stored | 976 | 660 |
| tiles baked again | 765 | 509 |

So the shares over 16.7 ms (65.5%, 2.6%, 16.2%) and the part costs depend on the screen size. By how much is **not known yet**: the comparison was one run each on a busy PC, so its times are not used. A quiet set at 1280 by 720 (A0 a959d9817, B0 7f6ee8df1, B3 813f2cfa6, which has UI's fix) replaces them. The sim's own cost and the fix's effect on profile reads (they still happen at both sizes) do not turn on the screen.
