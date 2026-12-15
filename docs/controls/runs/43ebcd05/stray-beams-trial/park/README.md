# The beam in space has no wait to drop (park, 2026-12-14)

Controls. Settles `stray_beams_input_test`'s one failure in Orb's state (the EP's ruling 4: say whether the drop rule or the trial is at fault).

## Neither: the check is out of date

`ownMove.dropOnPress` drops a release that is waiting on its target when the player presses something else (QA's tick 5220). With the beam trial on (`beamPlays.space`), `DirBeamMove.tryFire` goes straight to `_spaceFire` (`sim/director/beam_move.gd:287`): the beam fires `releaseTell` (6 ticks) after the release, or is refused at once with a word. There is no wait, so the beam is already gone when the check's Y press comes 8 ticks later, and nothing is left to drop. The drop rule is working as written (it is only reached with the trial off); the trial does what its comment says ("No wait"). A press inside the 6-tick tell doesn't drop the beam either, but the beam then fires within 100 ms of the release, which is the point of the trial.

## The patch

`stray-beams-trial.patch` (sha1 6f33e3209ec18004c7d6b966f0daf3b2abfbcec9, 1 file, 0 CR bytes), on main at 5df4d468e: `_release_wait` takes a `space` argument and pins `beamPlays.space.enabled` itself (the other keys of that block kept), so the three wait rows pass whatever the data says; one new row runs the trial on and checks that the beam fires on its own tell and the later Y press replaces nothing. It applies with `orb-state-stale-rows`'s hunk for this file (checked in order).

Proof: 23 checks, 0 failed on main's data, and in Orb's state with Pile-On off (the stale-rows pin is what turns it off in a normal run). Records: `docs/controls/runs/5df4d468/orb-state-reruns/`.

No sim, data or shipped file changes.
