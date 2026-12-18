# plain_fight: the duel read (Game Design rulings-2026-12-18 sections 1.1 and 6.1)

QA, 2026-12-18, for the EP. HEAD `6408dea1a` in a scratch tree, Orb's state (`orb-state.mjs`: 34 keys, 0 wrong), the switch forced with `DirPlainFight.setForce(0 or 1)`. Computer against computer, Protagonist against Rival, a duel (horde false), forms and power on (as Combat's Witness probe plays it), seating alternating with the seed (30 and 30). **60 duels a level, Medium and Hard, in four variants: off; on at the data's `guardFill` 0.002; on at 0.001 (halved); on at 0.004 (doubled).** The same seeds 1 to 60 in each. 480 matches, every one a K.O., all 96 chunks exit 0, three at a time at below-normal priority. Sim only; no picture.

## Verdict: four lines hold, one does not

| GD's line | Read | |
| :--- | :--- | :--- |
| Match length within noise | **Medium 349 s off, 325 s on (-24 s, -6.8%, z -2.2); Hard 483 s off, 403 s on (-81 s, -16.7%, z -7.6).** The 60 Hard matches on have their middle 80% at 347 to 463 s against 419 to 539 s off: a real shift, not noise. Medium is on the edge | **Does not hold at Hard; borderline at Medium. Goes back to Game Design** |
| Neither side under 1 in 4 at Medium | Protagonist 47% (on) and 53% (off) of the K.O.s; Rival 53% and 47%. Hard 57/43 on, 52/48 off. Each seating splits about evenly (Protagonist 12 of 30 and 16 of 30 on, at Medium) | Holds |
| Building sends at least half of today's | Medium 0.58 a match on against 0.73 off (ratio **0.80**); Hard 1.20 against 1.42 (**0.85**). Each mean is good to about +-0.2 to 0.3 | Holds |
| Witness 35 to 65% of branch picks | Medium **41.7%** (of 120 picks, CI 33 to 51), Hard **40.8%** (CI 32 to 50); both levels pooled 41.2%. (Off: 17.5% Medium, 33.3% Hard, 25.4% pooled) | Holds |
| Halving or doubling `guardFill` moves it under 10 points | Medium half -4.2, double +7.5; Hard half -1.7, double +5.8; pooled -2.9 and +6.7. Medium's double is the nearest to the line, and 120 picks make each share good to about +-9 points, so that figure is a point estimate near the line, not a margin | Holds on the numbers |
| Collateral reported | See below: structures lost and craters do not move; no civilians lost (0 by design) | Reported |

## Destruction and collateral (per match, on against off)

| Level | Structures lost | Craters | Building sends | All launches |
| :--- | :--- | :--- | :--- | :--- |
| Medium | 64.8 on, 61.1 off | 13.0, 12.3 | 0.58, 0.73 | 8.9, 9.5 |
| Hard | 99.8 on, 98.8 off | 25.7, 26.6 | 1.20, 1.42 | 19.6, 24.3 |

By the higher tier at the time (totals over 60 matches): Medium craters T1 to T4 178, 158, 177, 226 off against 165, 176, 179, 262 on; structure falls 52, 254, 895, 2,468 off against 55, 313, 867, 2,655 on. Hard craters 495, 312, 345, 441 off against 426, 312, 357, 448 on; falls 269, 566, 1,331, 3,765 off against 169, 456, 1,328, 4,036 on. Destruction at each tier stays in the same range (no tier test was run); the one visible shift is Hard's falls at tier 1 (269 to 169) is the one visible shift, and Hard's launches fall with the shorter match (24.3 to 19.6 a match). Civilians lost: 0 in all 480 (nobody dies).

## What it means for the trial row

The row (`docs/director/pending/plain-fight/trial-row`) goes to Orb's copy on a QA pass. This read has four lines held and one open, the length: I am not calling it a pass. If Game Design reads "within noise" as "no shift beyond what the build's own variation is" it does not hold at Hard; if the line is meant as "nothing goes flat", a Hard duel that is 17% shorter and still a K.O. every time may be what they meant. That is their ruling, not mine. Nothing in the numbers says the fights go flat: all 480 end in a K.O., the win split is even, destruction by tier is steady.

## Not covered

The picture and feel of a shorter Hard duel; Easy; the Pile-On (a duel read only); the Rival's and the other fighters' forms (only the Protagonist's Witness and Trial); the reason for the shorter Hard duel (not traced: the roam leaving the fight is the likeliest part, since it is what the switch takes away, but the read did not isolate it); a natural pairing other than Protagonist against Rival.

## Files

`tables.md` (the full tables), `records.jsonl` (one line a match, 480), `scripts/` (`plain_duel.gd`, the probe: copy it to the root of an imported tree and run `bash tools/godot-run.sh --path <tree> --script res://plain_duel.gd -- <matches> <baseSeed> --level=medium|hard --plain=0|1 [--gf=<rate>]`; `run_pd.mjs`, the chunked runner; `analyse.py`, the tables).
