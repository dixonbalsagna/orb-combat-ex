# beam-gap: a lone stream segment touches what it flew past (Simulation, 2026-12-21)

Encounter's note, through the EP: a beam's stream had a gap near the shooter, so a body standing close could go untouched (`docs/director/runs/cd667911/np-c-beams/README.md`). This park finds the cause and closes it in `SimBeamSeg.dist`.

Cut on 13aac01e8. It applies on 446ddeff6. Gates: `docs/sim/runs/13aac01e8/beam-gap/gates.txt`.

## The patch

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `beam-gap.patch` | 700a1c32 | `sim/core/beam_seg.gd` (`dist` and the header's line on what's inside); `sim/core/tools/beam_segments_check.gd` (a row) | Simulation's |

No grant: `beam_segments_check` already runs in CI. It applies with `git apply`; 0 CR bytes.

## The cause

A body is inside the stream when it's near the chain: the pieces between segments emitted one after the other, or a lone segment's point. It's touched once the front has passed it.

A beam fired with a hold of one tick (a snap) emits one segment, and that's all its stream ever is: a lone point jumping `sv` units a tick (100 at stage 1, 300 at stage 6), wider than its touch (85 to 210). The tick the front first passes a body, the point is anywhere up to `sv` beyond it. When that's farther than the touch, the body is never inside on a tick it's reached, so it's never touched. In a probe fired level in the air, a snap missed 116 to 144 of 298 bodies along its line at every stage, from 20 units out. A held beam missed none.

**Who meets it today:** a beam fired by the beam move pours for its stage's `lastsSec` (0.33 to 1.5 s), so its chain runs from the muzzle to the front, and nothing in real play fires a snap. Encounter's T46 row fires `DirBeamSpace.fire` directly, which gives a hold of one tick: that's where the gap showed. A lone segment can also be left when the ground spends its neighbours.

## The fix

A lone segment that has flown counts as the way it flew this tick, from where it was (one step back along its own velocity, which never changes) to where it is. A segment emitted this step, still at the muzzle, stays a point. Chains are as before.

Nothing else changes. With every beam in real play a chain from the muzzle, every hash is HEAD's, the trial's included.

**For Encounter:** with this in, `DirHorde.beamTouch` no longer needs its second test, the beam's straight line up to the front. That test also counts bodies near the straight chord of a bent stream, where the stream never went. Dropping it is Encounter's call; T46 passes either way.

## Gates

All passed. The record is `docs/sim/runs/13aac01e8/beam-gap/gates.txt`.

- **The new row** (snaps at stages 2 and 6 and a held beam, bodies on the line and 0.9 of the touch off it, 20 to 1,500 units out): 0 of 298 missed in each. On HEAD's code the same row fails: 124 and 139 of 298 missed.
- **Every hash is HEAD's:** the cross-machine hash trace, 306 lines, in main's data and in Orb's state (whose trial match runs the stream).
- beam_segments_check (full and `--ci`) in main's data and in Orb's state.
- Encounter's beam checks in main's data: beam_trial_check `--ci`, beam_ai, beam_front, beam_move, stray_beam, stick_check.
- horde_check (T46 among its rows): 447 of 447 in main's data, 449 of 449 in Orb's state (`--trial`).
- The trial's rollback and desync runs (five).
- Parity 90 ok, golden passed; determinism; load_split and its negative control.
- The CI data job: all 43 steps pass on 446ddeff6 with the patch applied.

beam_trial_check is a main-data check (its first row is "the switch is off on main"). In Orb's state it fails 20 rows on HEAD's code and on this one alike.
