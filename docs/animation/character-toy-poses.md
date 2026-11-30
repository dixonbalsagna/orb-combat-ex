# Poses for the character toy (Animation, 2026-11-30)

For `prototype/character-toy/`. P is the Protagonist, A the Anti-hero. Poses are in `data/anim/waves/<wave>.poses.json`.

## 1. Grab and throw poses

| Move | Pose ids (wave) | In the game today | In the toy (key poses) |
| :--- | :--- | :--- | :--- |
| Catch | `cl.hold.tie_reach` (cl1) | Yes | Yes: 3 (guard, reach, hold) |
| Tie-up, five grades | `cl.hold.seat`, `.ahead`, `.behind` (cl1); `cs.hold.set`, `.cave` (cl2) | Yes | Yes: 3 (behind, even, set) |
| Pummel for grip | `cl.hold.pummel_l`, `_r` (cl1) | Yes | Yes: 3 (seat, left, right) |
| Throw across, toward | P `zq.hurl`, A `zq.sling` (pair3) | Yes | Yes: reach, hold, then its `.load`, `.release`, `.follow` |
| Throw across, behind | P `zq.turn_throw`, A `zq.back_throw` | Yes | Mostly: a flat figure needs a flip of facing to show the turn |
| Throw down | P `zq.drive_down`, A `zq.spike` | Yes | Yes: the same 5 |
| Throw up | P `zq.lift`, A `zq.jolt` | Yes | Yes: the same 5 |
| Brace, pin (and the pinned body), carry, strain, refused grip, push apart | `cl.hold.brace`, `.pin`, `.pin_brace`, `.carry`, `.strain`, `.whiff`, `.apart` | No: posed, nothing sends them | Yes: 3 each (reach, the hold, release or `.apart`) |
| Tackle and carry; lift and throw (the zip's A button) | `zp.hold.tackle`, `.carried`, `.lift`, `.lifted`, `.throw` (pair2) | No: the zip has no grab reading | Yes: 4 to 5, with the dummy's `.carried` or `.lifted` |
| Bearhug; ankle grip and swing (Orb's examples) | none | No | Needs new key poses: bearhug 3, swing 5 (the circle drawn by the toy) |

- **A thrown body has no pose.** The game moves it and the ragdoll shapes it; the toy needs one "limp" figure of its own.
- **The tables behind it:** `data/anim/throws.json` (send to throw, hand placement), `clinch.json`, `grip_feed.json`.

## 2. Strikes both bodies share

**No strike pose is shared in play.** 37 blows have the same name in both, but each fighter has its own poses: `<prefix>.<blow>.chamber`, `.contact`, `.follow` (the same hand or foot in each).

- **`pr.` for P, `w1.` for A (34):** `jab`, `cross`, `hook`, `uppercut`, `backfist`, `overhand`, `haymaker`, `hammer`, `double_hammer`, `palm_heel`, `double_palm`, `spear_hand`, `twin_spear`, `short_elbow`, `rising_elbow`, `spinning_elbow`, `dropping_elbow`, `cross_arm_ram`, `front_kick`, `side_kick`, `low_kick`, `snap_round`, `roundhouse`, `axe_kick`, `spinning_heel`, `stomp`, `sweep`, `drop_kick`, `short_knee`, `rising_knee`, `driving_knee`, `headbutt`, `shoulder_check`, `body_ram`
- **`ph.` / `rb.` (1):** `body_hook`
- **`pm.` / `rm.` (2):** `knee_hook`, `lift_kick`
- **One fallback set is literally shared** (`data/anim/keysets.json`): `strike.jab`, `cross`, `hook`, `upper`, `kick`, `round`, `elbow`, `knee`, `headbutt`. It plays only when a fighter has no piece for a blow.

**In the toy:** yes for all of them, 3 key poses each (chamber, contact, follow), plus guard at each end. Spinning blows lose their turn on a flat figure unless the facing flips mid-move.

## For the toy's figure

Each pose is a few numbers: `hips` (offset), `lean`, `hand_r`, `hand_l`, `foot_r`, `foot_l` as `[forward, up, side]`, with a fighter about 80 tall. Dropping `side` gives a stick figure, and the numbers can be copied into the toy's own data block.
