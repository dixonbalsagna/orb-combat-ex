# The spear tackle: what the bodies need (on paper)

Animation, 2026-12-21. The rules are Game Design's (`docs/design/co-op-setups.md` section 5) with Controls' read (`docs/controls/pending/reads-2026-12-21/spear-tackle-on-a.md`): hold the grab at a flying enemy, fly to it, carry it on in front at half your speed until you let go, 90 ticks pass or a surface ends it. Nothing here is built.

## The moments, and what draws them

| Moment | Tackler | Carried | Exists or new |
| :--- | :--- | :--- | :--- |
| The press, and the flight in (10 ticks or more) | the run to a meeting point | the tumble it is already in | **Exists:** the zip's `run_tell` and `run` (`pe.dash.*`, `w2.dash.*`), the lean along the path, the copies along the lunge |
| Let go early, or a miss | pulls up, hands open | unchanged | **Exists:** `cl.hold.whiff`, the braced stop |
| Contact | arms round the waist, shoulder in | folds over the shoulder | **New:** the catch, for a body met back first and chest first |
| The carry | near level behind it, legs trailing | jack-knifed ahead, limbs flung back by the speed | **New:** an air drive and an air carried. The zip's `zp.hold.tackle` and `.carried` are the right idea but stand on the ground (a foot planted, heels dragging) |
| A player carried fights it | hangs on | strains, twists | **Exists:** `cl.hold.strain`, `cl.hold.pummel_l` and `_r` |
| Let go, or an attack: spike or throw | the grapple's throws | the sim's send and the ragdoll | **Exists:** `zq.drive_down` / `zq.spike`, `zq.hurl` / `zq.sling`, `zq.turn_throw` / `zq.back_throw`, `zq.lift` / `zq.jolt` |
| A wall | stops at the face | meets it first | **Exists** (parked, `wall-body.md`): the carried body goes through, sticks or bounces; the tackler takes `wh.face_hit`, or follows through the hole |
| The ground | 24 ticks staggered | buried | **Exists:** the landing and get-up poses, `ag.embed`, the stagger |

A pack body carried needs nothing of its own: it is the same skeleton, so it takes the carried poses.

## New work

- **Poses, about 7**, in one wave: the catch (the tackler 1; the caught body back first 1 and chest first 1), the drive (1 a fighter, so the Protagonist's is open and loose and the Anti-hero's narrow and straight), the carried body (back first 1, chest first 1).
- **One layer** that holds the pair together: the hands seated at the other's waist by the grip reach that the grapple already uses, the carried body drawn ahead of the tackler, both tilted along the path.
- A test on the real sim, and the joint and Legal checks on every carried tick.

## Legal and the picture

Carried by the waist, never the head or neck; the carried body whole and in view every tick, its face and chest not pressed into the holder; no glow at the hands; at most 3 body heights a tick (g03, g08, Game Design's line). It goes in front of the tackler, which keeps all of that easy: the two silhouettes overlap only at the waist.

## What I need from others first

| From | What |
| :--- | :--- |
| Simulation | the pair's flight, and three events: the flight starts (with the tick contact is due), the grip closes (who, and which way the caught body faces), the carry ends (why: let go and which way, the cap, a building, the ground, dropped). If the carried body meets a building, the meeting's `building_hit` names it, as for any sent body |
| Encounter | the duel's follow-up and the pack's catch use the same three events |
| Camera | the pair framed as one body while carried |
| VFX | the trail on the pair, and the hit at the wall or the ground |

The sim's two positions must be a fixed gap apart while carried (a little over half a body height, carried ahead). The layer can absorb a few units of slack, not a drifting gap.
