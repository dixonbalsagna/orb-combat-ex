# snap_check: eight seeds for the computer-against-itself row (audio, 2026-12-21)

**Why.** CI on 932f5d3d7, Orb's full state: `audio/tools/snap_check.gd` "every snap that leaves has its push-off, and nothing else does" failed with `0 snaps flown`. The row needs at least one snap to mean anything, and the computer snaps rarely: in Orb's state seeds 5101 to 5103 happen to fly none. The game is right (every scripted snap in the same run has its push-off; the sound and the sim are unchanged).

**Cause.** Not one switch. Putting any of `plain_fight`, `interrupts` (beam_trial, grab_charge, kept_target) or `shots` back to main's value gives 2 or 3 snaps; the three seeds are just on the edge, so any AI change moves the count.

**Fix (check side).** Eight seeds (5101 to 5108) instead of three. Measured on a fresh copy of main bd0cd1e41: Orb's state 7 snaps, 7 push-offs, 0 fails; plain main 8 snaps, 8 push-offs, 1 miss said and heard, 0 fails. Runtime about 1 min 40 s.

**Apply.** `snap-check-seeds.patch` touches only `audio/tools/snap_check.gd` (Audio's file). `git apply --check` passes on main.
