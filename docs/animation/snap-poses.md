# The snap on the body (Animation, 2026-12-02)

For the gravity well: Encounter's snap (`docs/director/pending/snap/`). Render only; the sim is read, never written. `--no-snap-poses` is the before.

## What each cue draws

| Cue | The body | Protagonist | Anti-hero |
| :--- | :--- | :--- | :--- |
| `lunge_light` or `lunge_heavy` with `source` "snap" | The lunge's crouch as today, then **the dart**: a push off the back foot, then the body flies behind its lead forearm, tipped up or down toward where the rush is going (50 degrees at most), for the flight's ticks | a flat blade across ahead of the face | a lower ram, forearm plate squared, fists |
| `snap_miss` "commit" (he slipped it) | **The whiff**: over-reached, carried round past the spot, a look back over the shoulder, back to guard (28 ticks) | | caught low and twisted |
| `snap_miss` "drift" (it stopped short) | **The stop**: lead heel thrown out as a brake, laid back, a rock forward, guard (24 ticks) | | stamped, sunk deeper |
| `snap_miss` "escape" (he got away) | **The reach**: the arm stretched up the line he left by, standing to watch him go, letting it drop (30 ticks) | head tipped | drawn up tall, glaring |
| `charge_in_place` | **The held charge**: a taunting set sat back on the rear heel with the loaded hand cocked, sinking over half a second into a deep coil that pumps while it waits | chin up, head to one side, open blades | looking down the nose, fist by the ear |

- **Ends.** The dart ends when the rush does, or when a blow, a state or an exchange takes him. A miss has no punish window, so anything he does next (a press, a flight, a rush, a blow) takes over in 6 ticks. The held charge ends on `charge_light` or `charge_heavy` (it flies in), `charge_feint` (let go, with no flight peel), a blow, a stun or an exchange.
- **The held charge's loaded arm** stays as the taunt set it while the trunk sinks under it: blending to a second solve of that arm swung the hand down past the hip.
- **Rulebook.** No hand in the hip zone on a held pose, no beckon, no arms wide, no limb above 80, no head-first dive; the Anti-hero keeps fists. The new held poses are classed in `anim_held_lint.gd` (`sn.charge` charge, `sn.` rest). A trailing arm passes hip height for a few ticks in some swings; nothing is held there.
- **Reduced motion** draws all of it at 60%.
- **Numbers** are in `data/anim/agency.json` (`snap`, `snap_miss`, `in_place`); the poses in `render/anim/tools/waves/snap1.mjs` (wave `snap1`, 26 poses).

## The one line outside Animation

The snap sends the lunge's cues and no cue of its own. `grant-encounter-snap-mark.patch` has `sim/director/bands.gd` set `source` "snap" on the start cue of a snap. Without it the misses and the held charge still draw, and the dart does not. Camera and VFX read the cue's name, not its source.

## With the well off

No cue carries the mark and neither new cue is sent, so nothing draws differently (`anim_check`: a lunge without the mark is the lunge as before, bit for bit). The wave's 26 poses do join the bake queue.

## Checked

`anim_check` `_test_snap_poses`, both fighters, through the real event path with hand-made cues: each shows (17 units or more), stays inside the joint limits, adds no jump of more than 12 units a tick to head or pelvis or 24 to a hand, keeps a grounded foot within 8 units of the floor, tells the three misses apart (24 units or more) and hands back. Stills (staged in the web build with both computers off): `docs/animation/private-img/snap-poses/`, not in git.

Not checked: play by a person, and the look beside the reference build with the well on.
