# Animation's parked patches

Nothing of Animation's is parked unlanded (checked 2026-12-18 on 670a3fc52). Every park below is on main; the patch files went with the clean-up and, for the tracked ones, are in git history. New parks go in a folder here, with a README.

## Landed, by date

| When | Parks | Landing |
| :--- | :--- | :--- |
| 2026-10-13 to 10-31 | the eighteen patches, the eight (lunge-crouch, flight-locomotion, ground-locomotion, hit-reactions, air-recovery, secondary-motion, pop-juggle, ragdoll-families), incremental bake, pose-drain, tick-cost, lead-in, follow-through, solve-carry, stomp, stamp, bake-pace, solve-cost, stick-class, pieces23, water-checks, standing-beats | b328017b, 96944eff, 7de33ae4b and the batches around them (`git log -- render/anim`) |
| 2026-11-06 to 11-08 | beam-shove, stick-pre (+ratchet, schema), flight-strikes (+schema), air-brake-looks (+schema) | 3c9005ac4, a8bc66e25, 4890bdd9f |
| 2026-11-22 | step-up, gw1b-pins, water-tile-check | c4f580002, aebda66a5, 233134641 |
| 2026-12-03 | snap-poses, charge-plant, drive-palm-chamber, brawl-charged-release, brawl-enders, spark-y-derive | 68f70b781, f0059cb5c, 5181c0e2b, ba80e849b, 655ada2b8, 514638f14 |
| 2026-12-11 to 12-15 | pack-reel, grunt-shrug, flurry-half, carry-pose, charge-carried, charge-handin, charge-flight, anim-parts, loose-checks, orb-state-rows, nod-row, pack-speed-rows, pack-reel-rows, push-set-reels, zip-lead-cap, w9b-anim-pins | `git log --grep` the name |

## Still open on the landed work

- The pop park has no study scenario and no before/after clip (the other seven of the eight have clips).
- The ragdoll families wait on Orb: play a build and say which families to push.
- The own-ending winner's beat waits for Camera's K.O. flight shot (docs/animation/ notes; measured 2026-12-15: the winner is large on screen only while the loser still flies).

## Open work (2026-12-18, the attack polish for the alpha)

Parks go here as they are made: `heavy-follow-through/` (data), then the rush brace, the heavy chambers and the post-contact hop.
