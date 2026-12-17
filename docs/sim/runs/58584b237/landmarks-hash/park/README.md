# landmarks-hash (Simulation)

The EP's brief of 2026-12-17: World's `WorldLandmarks.sees` and `inSight` (58584b237) read `data/biomes/landmarks.json`'s "lens" block, and Encounter will soon call them from the step (Pile-On's rest swing, tips and shown list). The file then shapes play, so it must be in a replay's data hash. Made on 58584b237. Both patches apply on b13a76db0, and none of their files changed in between.

**The file already shapes play today.** `WorldLandmarks.inView` reads its "sight" and "peaks" blocks. Its callers are Pile-On's rest swing, tips and shown list, and the launch's landmark swing (`DirSwing.lmOn`, the `landmark_swing` trial row), which can run in any match. None of it was in the hash, so a replay made before an edit to the file could drift instead of being refused.

## landmarks-hash.patch (lands with or before Encounter's switch to inSight)

`sim/core/replay.gd` `SimReplay.dataHash`, inside the field-world block (gen 3, where `inView` returns anything): the whole of landmarks.json goes into the hash, canonically, as `rings.turn` does, when the match is a Pile-On (`"horde"`, else the data's switch, as horde.json's own fold) or the landmark swing is on. `sim/core/tools/parity.gd` gets a row checking that a changed file moves the header of such a match and of no other. It sets the landmark switch both ways itself and puts it back. It also checks that a Pile-On's replay on a field world plays back, and is refused as other data once the file has changed.

**What moves** (`gates.txt`, every setup before and after):

| | main's data | Orb's full state |
| :--- | :--- | :--- |
| a duel on a field world | **same** | moves (the landmark swing is on there) |
| a duel in the arena, or on a gen 2 planet | same | same |
| a Pile-On on a field world | moves | moves |
| a Pile-On in the arena | same | same |

So on main's data no duel's hash moves, and parity's golden passes. In Orb's state, a duel on a field world moves, because the landmark swing reads the file there today. That's the trial row's own scope, so it isn't an extra cost. A saved replay of either kind made before this patch is refused as other data, as after any change to horde.json.

## replay-xproc-horde.patch (stands alone)

`sim/core/tools/replay_xproc_check.gd` names `"horde": false`. Its AI-versus-AI matches test the computer's level reaching a duel. In Orb's state they were Pile-Ons, where Hard, Easy and Medium end the same, so the check failed there before and after the landmarks patch. They start through `SimReplay.recorder`, which the horde-default lint doesn't count, so it was never on its list (Tools has that gap).

## Checked

- parity on main's data with the patch: 90 rows ok, 0 failed, the golden passes, and the new row is ok.
- The new row run in both states by a probe copy: ok.
- replay_xproc_check with both patches: passes on main's data and in Orb's state; its negative control catches 4 of 4 breaks in both. In Orb's state, Medium's header is the new field-world duel hash, and fresh processes agree on it.

    git -c core.autocrlf=false apply docs/sim/pending/landmarks-hash/landmarks-hash.patch
    git -c core.autocrlf=false apply docs/sim/pending/landmarks-hash/replay-xproc-horde.patch
