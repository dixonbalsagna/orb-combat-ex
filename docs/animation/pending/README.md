# Animation's parked patches

Parked and not landed: `heavy-chambers/` and `body-forms/` (below). Every other park listed is on main; the patch files went with the clean-up and, for the tracked ones, are in git history. New parks go in a folder here, with a README.

## Landed, by date

| When | Parks | Landing |
| :--- | :--- | :--- |
| 2026-10-13 to 10-31 | the eighteen patches, the eight (lunge-crouch, flight-locomotion, ground-locomotion, hit-reactions, air-recovery, secondary-motion, pop-juggle, ragdoll-families), incremental bake, pose-drain, tick-cost, lead-in, follow-through, solve-carry, stomp, stamp, bake-pace, solve-cost, stick-class, pieces23, water-checks, standing-beats | b328017b, 96944eff, 7de33ae4b and the batches around them (`git log -- render/anim`) |
| 2026-11-06 to 11-08 | beam-shove, stick-pre (+ratchet, schema), flight-strikes (+schema), air-brake-looks (+schema) | 3c9005ac4, a8bc66e25, 4890bdd9f |
| 2026-11-22 | step-up, gw1b-pins, water-tile-check | c4f580002, aebda66a5, 233134641 |
| 2026-12-03 | snap-poses, charge-plant, drive-palm-chamber, brawl-charged-release, brawl-enders, spark-y-derive | 68f70b781, f0059cb5c, 5181c0e2b, ba80e849b, 655ada2b8, 514638f14 |
| 2026-12-11 to 12-15 | pack-reel, grunt-shrug, flurry-half, carry-pose, charge-carried, charge-handin, charge-flight, anim-parts, loose-checks, orb-state-rows, nod-row, pack-speed-rows, pack-reel-rows, push-set-reels, zip-lead-cap, w9b-anim-pins | `git log --grep` the name |
| 2026-12-18 | the attack polish: heavy-follow-through (49 rows + the follow-through row fix), rush-brace (+ Tools' grant), set-back-latch, rush-ring, kept-capsules | 23a3c1144 |
| 2026-12-18 | ci-fixes: set-back-latch eases instead of holding (socket_check), the Orb-state roof row gets 120 ticks | landed with the CI fix, after 23a3c1144 |

## Still open on the landed work

- The pop park has no study scenario and no before/after clip (the other seven of the eight have clips).
- The ragdoll families wait on Orb: play a build and say which families to push.
- The own-ending winner's beat waits for Camera's K.O. flight shot (docs/animation/ notes; measured 2026-12-15: the winner is large on screen only while the loser still flies).

## Open work (2026-12-18, the attack polish for the alpha)

- `heavy-chambers/` (independent, applies on main; push set, whole anim_check, joint lint and flash rows clean): six heavy blows with a wind-up of their own, the old ones kept as twins (`--old-chambers`). Waits for Orb's look at the contact sheets (in Orb's homework).
- `body-forms/` (2026-12-19, T1; needs Rendering's and Tools' grants; `heavy-chambers/` still applies after it): forms as data, hair and girth on the same bones; no fighter listed, so nothing changes in the game.
- Still to do, after Orb's word: the Anti-hero's chambers (rival2, rival4), `ph.body_hook` and the lights; the four quieter chambers pushed further if Orb asks.
