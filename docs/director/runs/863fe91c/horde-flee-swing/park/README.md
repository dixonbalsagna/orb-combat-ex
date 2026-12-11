# horde-flee-swing: a chaser flying flat out never tilts your ring

Encounter, 2026-12-11. Built on main 863fe91c8. Records: `docs/director/runs/863fe91c/horde-flee-swing/`.

**The brief (the EP).** The noise fix only: pack bodies never ask the flee swing, so a speedster flying flat out can't tilt your ring (Game Design's `pile-on-tuning.md` section 3, rule 1).
- Leave the player's own nudge as it is.
- Add none of the new target swings (the 15° for 30 ticks tilt, hold to go's chase swing, a felled body's jolt): Pile-On's ring stays steady unless Orb asks after playing.
- A row that a flat-out speedster can't swing the ring, with a negative control.
- The golden is unchanged.

## What was wrong

`DirSwing._fleeTick` (one-on-one's flee rule, swing.json `flee`) checks every 60 ticks for any AI-run fighter flying flat out more than 3,000 units from its rival, and offers a swing toward a place ahead of it.

In Pile-On the pack bodies are AI-run fighters too. A speedster flying flat out at you from 40 bh counts as "fleeing" its rival (seat 0). In the ring note's runs that asked a +28° swing toward a building (`docs/director/runs/fdbc83d9/horde-tougher-2/ring.txt`, seed 1002, wave 6, flat AI: 3, a speedster).

## The change (`horde-flee-swing.patch`, Encounter's own files, sha1 a7df44c7055ddf56cb185442cd3e7d7d43b2060a)

- `sim/director/swing.gd`, `_fleeTick`: with the horde on, a pack body (`f.hd.kind != 0`) is skipped. One-on-one is untouched: the condition starts with `S.hordeOn`.
- `fleePackForTests`: a tests-only static, false. It puts the old rule back for T17's negative control only.
- **Not touched:**
  - the nudge (your own flat-out flight, under 2.3°, silent);
  - the brawl swing (no exchange runs in Pile-On);
  - the jolt and the launch swings (no horde path asks them).
- `sim/director/tools/horde_check.gd`: T17. A speedster staged 45 bh from seat 0, flat out away from it, at the flee rule's own tick:
  - 0 flee asks in the feed;
  - the negative control (the old rule) asks 1 for the same body.

The patch applies to main alone, and before or after the frozen `horde-tougher.patch`, in either order.

## Checks

All on main plus this patch (records: `gates.txt`):
- **The golden doesn't move:** regenerated, it's byte-equal to main's. Parity: golden check passed.
- Validate: 352 files, 0 errors. Determinism lint ok (self-test ok). Ratchet ok.
- **horde_check 226 of 226**, including T17:
  - "no flee swing asked (0 asks; flat out true, the ring on true)";
  - its negative control: "asks it for the same body (1 asks)".
- swing_check, swing_legal_check, swing_landmark_check: 0 failed.
- Simulation's horde gates on the first block of twelve: 0 failed.

## Limits

- The row stages one body at the rule's tick. Whether Orb felt this swing as "the flight path changed" is a guess: it was rare in the runs (one flee swing in three whole runs on main's data, with a pad that flies flat out on purpose).
- A pack body can still drive the nudge in principle. The nudge reads an AI flier when no human is flying flat out by choice (`_flyer`). None was seen in the runs (every nudge's feed line had no AI flier), and the brief left the nudge alone.
