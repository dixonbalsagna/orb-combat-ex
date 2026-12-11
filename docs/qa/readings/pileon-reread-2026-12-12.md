# The Pile-On re-read (QA, 2026-12-12)

**For:** the EP, Game Design, Encounter. **Tree:** main `e7c933a0d`, which has Encounter's refill at the fall (`877399502`, switch off) and the grunt shrug (`f3d26a07f`, on). **Before:** `pileon-read-2026-12-11.md` (`01005e31a`). **Records:** `docs/qa/runs/e7c933a0d/pileon-reread/`. A reading; no human played.

**How, as Game Design ruled (`rulings-2026-12-11.md` §2).** Orb's two-PC build's data (every trial switch, the planet dials and Pile-On on), Medium, scripted pads that now **fly to their kept target**. Read two ways: **(a) as shipped** (flight off), **(b) flight on** (`horde.json` flight.enabled, in a scratch copy). The **mixed pad** (60% light, 20% medium, 20% heavy, defends half) reads targets 1 to 5, 10 runs a cell alone and with two. The light-only Medium pad and the mash pad (light only, 6 a second, never defends) are reported. 3 jobs and then 2, below normal. No script errors, every run cleared wave 8, **nobody went down**, no stalls.

## Targets 1 to 5, the mixed pad

| # | Target | (a) shipped, flight off | (b) flight on |
| ---: | :--- | :--- | :--- |
| 1 | Twelve fodder 8 to 16 s alone | 12.3 s (10.1 to 13.5): IN | 12.7 s (10.8 to 14.3): IN |
| 1 | A grunt takes 1 heavy or 3 (bruiser) / 2 (speedster) presses | 0 felled by fewer: IN | 0: IN |
| 2 | Half the falls by a medium or heavy, a third by a heavy | 62% / 40%: IN | 62% / 39%: IN (two: 59% / 36%) |
| 3 | Body lost alone 20 to 45% | **35%** (29 to 41): IN | **44.6%** (40 to 49), **4 of 10 runs over 45**: at the line |
| 3 | At least 30 wind-ups a minute | 59: IN | 70: IN |
| 3 | Mash loses at least as much as the mixed pad | 42% against 35%: IN | **42% against 45%: OUT** (3 points less) |
| 3 | Mash clears at most 20% faster | **33% faster** (5:17 against 7:52): OUT | **31% faster** (5:17 against 7:40): OUT |
| 4 | Run 6 to 9 minutes, aim 7:30 to 8:00 | 7:52: IN | 7:40: IN |
| 4 | Waves (s) | 35 40 43 48 53 58 58 68: IN | 36 40 44 46 50 53 58 64: IN |
| 4 | Two or more in the fight 60% of each wave, none at most 10% | mean 60%; **43 of 80 waves under 60%, 42 of 80 over 10% empty: OUT** | mean 93% (worst wave 67%), none 1% (worst 7%): **IN** |
| 5 | Two: each loses 10 to 35% | 11% (7 to 14): IN, at the edge | **25%** (20 to 30): IN |
| 5 | Two: nobody in reach at most 35% of a wave | **worst wave 52%: OUT** | worst wave 13%: **IN** |
| 5 | Two: run 6 to 8 minutes | 7:35: IN | 6:22 (6:15 to 6:33): IN |

## What this says

- **Encounter's read stands.** With flight on, the mixed pad alone loses 44.6% on average (3 of 6 runs over 45 for the first read's nearest-body pad, 46%; 4 of 10 for the pad that follows its target). The pad that follows its target does not change it (35% against 35% off, 45% against 46% on), so GB-021's trigger is **at the line, not clearly past it**, and it is Game Design's call. Flight takes the field from empty 12% of the time to 1%, and each of two from 11% to 25%.
- **The grunt shrug works, and half of GB-020 is open.** 0 of about 12,700 lights that landed on a winding grunt spoiled its wind-up. Mashing still clears **27 to 39% faster** (limit 20%; 33 and 31% alone, 39 and 27% with two), so the speed half fails in every cell and Game Design's fallback (a light within 10 ticks of the last counts half) is next in their order. With flight on, the mixed pad loses more than the masher (45% against 42%), so "mash loses at least as much" fails there; with two, 25% against 20%.
- **The light-only Medium pad now loses 57%** alone (52 to 63; 32% with two), up from 46% on the first read, and still clears every wave. It is the shrug's cost, not the pad: flying to the nearest body also reads 57%. A reported row, outside target 3's band.
- **Hard rows:**
  - A felled body holding its place while a flight slot is free: **0.** 15 times a body was held in the same tick one of the seat's two fliers landed, after the carry was tried (GB-023).
  - A light spoiling a grunt's wind-up: **0** of about 12,700.
  - A grunt felled by fewer presses than its row: **0.**
  - Fliers a seat: at most 2.
- **Unchanged since the first read:** no heavy fall hits a house (roof send still off and unwired), and the ring never swung in any run.

## Against the last read

The first read's nearest-body pad (flight off): mixed alone 29%, two 9%; Medium pad alone 46%. Now 35% and 11%, and 57%: the shrug lets grunts swing through lights, so every pad takes more.

## Limits

Scripted pads, Medium only; Easy and Hard not re-read. A person flies, defends and picks targets differently. Camera's calm fix had not landed, and the views for flight were not read.
