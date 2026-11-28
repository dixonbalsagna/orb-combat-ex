# Wave 1 re-cuts: the stand-in's check

2026-11-28, about 11:25 PST. For the EP. Checked against `docs/ep/reviews/wave1-combat-parks-review.md`: `docs/director/pending/grab-charge/` (`grab-charge.diff` 89f69aa6) and `beam-trial/` (`beam-trial.diff` 28ca06bf), with the records in `docs/director/runs/8b80b7e1/wave1-recut/` and QA's baseline (`docs/qa/runs/0afd8f05/combat/table.md`).

**Read, not run.** By hand, no panel. I read both READMEs, every record, and the beam patch's new file line by line. For grab-charge I read the records and the rows, not the whole patch again.

## Verdict

| Question | Answer |
| :--- | :--- |
| Land both, switched off? | **Yes** |
| B1, B2, M1, M2, M3, G2 | **Closed as ruled** |
| M4 | **Closed at an even start.** Not from the start a player gets when they fire back (N1) |
| M5 | **Closed if UI's park lands with it** and one played struggle shows the two fit |
| G1 | **Still open:** nobody has counted whether a full charge lands |
| G3 | The lever is kept. I can't see the tapped B in the clips |
| New, for Orb's build | **N1 and N2.** Neither breaks anything; both decide whether Orb can judge what the trial is for |

## New

**N1. Struggles almost stop happening, and the one a player makes on purpose starts lost.**
- **How often:** 0.47 a match on Easy and 0.35 on Medium, against the baseline's 3.81 and 5.64. The kit player fired 17 beams a match and got one struggle every two matches.
- **Why:** both fronts must be in flight at once. A beam crosses its whole reach in about 0.7 seconds, and a fire-back leaves 6 ticks after the release. The pair is beyond 12.5 body heights for only 5 to 7% of a match.
- **Where it starts** (my sums, not run): firing back a quarter of a second after the warning, from 3,000 or 4,000 units, the fronts meet about three quarters of the way to the one who answered. The rule holds it at 0.75 (`clash.startMin`).
- **From there, holding can't win.** Eight pulses of hold move the point 0.24. That leaves it 0.01 on his side: a draw if Easy lands nothing, a loss if Easy lands one pulse (about 82 in 100).
- **The check's 85 wins start every struggle in the middle** (`meetMid = 0.5` in `beam_trial_check`). The same sums give 83 there, so I trust them here.
- **Why it matters:** Orb said "I still don't think i've won any beam struggles", and wants players to "create these encounters on purpose". As cut, the player who makes one is the one who starts behind, and the computer has no rule to fire back (the patch gives it only the step out), so Orb will rarely be the one ahead.
- **Ask Encounter:**
  - the start points of the batch's 82 struggles (the `beam_meet` cue carries it);
  - one row: fire back 15 ticks after `beam_coming` from 1,500, 3,000 and 4,000 units. Does a struggle start, where, and does only holding beat Easy?
- **Ask Game Design** (data only):
  - `startMin` nearer the middle (0.4), or a stronger hold;
  - the computer firing back at its level's rate, so struggles happen with the player ahead.
- **Until then, Orb's play page should say** how to make a struggle (fire back from range, as early as you can) and that they are rare.

**N2. "More reliable" isn't shown yet.**
- The player's full hits fell from 61.5% to 24.0% of beams on Easy, and from 49.2% to 12.4% on Medium. Part hits are now 58 to 66%.
- That may still be more damage for each beam, or less. The record doesn't say.
- **Ask:** damage dealt for each beam fired, trial against baseline, both levels. The batch's events have it.

## The earlier items

**Beam trial**
- **B1 closed.** The trial's slots now start after grab-charge's four (`beam_space.gd` `_b()`), and the check writes them and reads the others back unchanged.
- **B2 closed.** 200 matches with both switches on: 0 errors, none that never end, lengths 335 and 336 against 368 and 340, player wins 78% and 14% against 81.5% and 15%. A beam's touch ends a charge in place, with its row.
  - Not answered: wounds for each beam, on against off.
  - The batch ran 06:59 to 08:56 and the parks were cut at 11:16. The tally names the base, not the park hashes. One line from Encounter that it ran this cut.
- **M1 closed** as I asked: a brawl isn't a lock, and a passed front skips only its own 40%. Three rows.
- **M2 closed.** The beams must come within their two half-widths.
- **M3 closed.** It steps out 7, 22 and 32 times in 40.
  - By reading: it stops waiting when the front reaches the beam's end (`x.p < 1.0`), not when the beam goes out as the README says. Its own plan may then fly it back into the lit beam. One row would show it. It only makes the computer easier.
- **M4:** 85 wins and no draws from the middle. See N1.
- **M5:** UI's park (`docs/ui/pending/beam-trial-hud/`) has the three pieces: the prompt in the new words, the count-in's answer, and "IN THE BEAM" on the plate. Its README says it was built from a description, with the re-cut not on disk and no played match. One struggle played with both applied closes it.
- **Small:**
  - Nothing reads `beam_coming` yet: not UI (by choice), not Audio, VFX or Controls. A beam coming at you has only the lit hand and the beam.
  - The twelve beam fields are still unhashed, as agreed for a trial.

**Grab and charges**
- **G1 open.** The batch helps: heavies interrupted fell from 14.2% to 5.3%, and charges lost with the brawl from 219 to 62. But "released" is counted, not "landed". The same ask stands: of full charges let go on Easy and Medium, how many hit, by the computer's answer. The leash (C2) and the timing table are still not built.
- **G2 closed.** Let go between the first flash and full, the price comes back and it lands as a tapped heavy. The re-cut also found that this release was landing as a medium (20.2) and fixed it (51.5).
- **G3:** `heavyWindOnArrival` is kept. The README says the clip scenarios are "as before", so the tapped B from range beside the held one still needs adding.
- **Small:** the batch has 1 of 84 grab tries on Easy from further than 0.6 body heights; the check says none. Worth the seed.
- **New in the re-cut and sound by its rows:** a charge that outlives the brawl (C5), the flight strike meeting a charge by weight, the stick planting at its own dwell.

## Order I'd take
1. Land both, off.
2. Encounter: the N1 row and start points, N2's number, G1's count, the batch's cut. All from records or one short run.
3. Game Design: N1's levers.
4. The trial build once UI's park is in with it, with N1 on Orb's play page if it isn't ruled by then.
