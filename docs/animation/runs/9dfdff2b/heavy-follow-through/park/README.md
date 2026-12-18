# heavy-follow-through (Animation, 2026-12-18)

Data only: `data/anim/follow_through.json`. No code, no schema, render only (the file is outside the sim's data hash). The attack-polish brief's P2.

## What changes

49 heavy key sets of the Pile-On and duel pools (prefixes `pr`, `ph`, `rb`, `rm`, `w1`; `stomp` kept) get the heavy figures the follow-through account (`docs/animation/follow-through.md`) names, which the later `pr.*` pieces never received:

| Limb | drive | dip | ticks | was |
| :--- | ---: | ---: | ---: | :--- |
| hand | 4.0 | 2.4 | 12 | 1.5, 1.0, 8 (the medium hand's figures) or no row (pr.hammer, pr.double_hammer, w1.overhand, w1.haymaker and 20 more) |
| foot | 3.5 | 3.2 | 12 | 2.0, 1.8, 10 |
| knee, elbow, head, shoulder | 3.0 | 2.6 | 12 | 2.0 or 1.5, 1.8 or 1.0, 10 or 8, or none |

25 rows raised, 24 added. Lights are untouched: the account found a light's handover left a contact 6 units short.

## Measured (Pile-On, 16 blows a weight, Orb's state, 670a3fc52)

Pelvis against its own contact pose, 5 ticks after the contact:

| Press | Forward before, after | Sunk before, after |
| :--- | :--- | :--- |
| medium (Y) | 3.4, 6.9 | 1.7, 3.3 |
| heavy (B) | -6.9, -4.2 (still recoils: the set-back hop, see below) | -2.8, -1.0 |

The one-tick step after contact rises a little on mediums (worst 7.3 to 11.1, under the account's 12 line).

## Second patch (found by the whole anim_check, 2026-12-18)

`follow-through-row.patch` (anim_check.gd, one line): the follow-through section's "a lone blow that is not listed" row used `double_palm` for the Anti-hero, which this data now lists (a heavy), so it read a 5.7-unit difference. It now uses `twin_spear`, a light blow no row lists. Apply it with `heavy-follow-through.patch`; the section passes (12 checks) and the whole check's only failure was this row. The push set never ran it.

## Checked

- `node tools/validate.js`: 0 errors.
- Push set in Orb's state: 0 failed. Whole anim_check with all six parks stacked: 122 sections, 11,942 checks, 1 failed (this row; fixed by the second patch, section re-run 0 failed).
- Joint-limit lint (`joint_scan.gd --strict`, seeds 4 and 12345, 2400 ticks): exit 0, 0 of 1166 poses.

## Not checked, and what this does not fix

- The look gate stills and the flash modes: stills of the three heavies will come with the chamber park (P3), since at the Pile-On camera a 4-unit drive is 2 pixels.
- A heavy still recoils after contact (the pelvis 4.2 back at 5 ticks): the landed blow's set-back (up to 40 units) hands to the exchange's own retreat at the hold's end, and the body hops forward up to 13 units in one tick. That is P4.
