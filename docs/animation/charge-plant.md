# The charge planted in place, on the body (Animation, 2026-12-02)

For the grab-and-charges trial (`docs/design/grab-and-charges.md`, section 2d). Render only; the sim is read, never written. Behind `interrupts.json` `grabCharge.enabled`: off, the cue is never sent. `--no-plant-poses` is the before.

## What the player sees

1. B or the strike stick held in the mid band: the lunge's crouch, as today.
2. He plants (B at tick 10, the stick at 12; Encounter's `charge_plant`). **The crouch stays 4 ticks more**, the same 4 that Controls holds the pad's pulse (`delay_ticks`, checked against `SimHaptics.PLANT_LOOK_TICKS`).
3. **Then the charge, as a held start** (the table below), loading on the charge's clock and trembling once it is full.
4. Let go, dropped, lost or taken into a brawl: it gives way over 6 ticks to whatever takes over.

A slow tap let go inside those 4 ticks shows no charge at all.

| | B | The stick, by its direction |
| :--- | :--- | :--- |
| Protagonist | the held coil `sn.charge_p` (the same as the charge held in place after a snap's taunt) | `pz.lifting_heave`, `plunge_blade`, `turning_edge` chambers; toward, its own `sn.charge_drive_p` |
| Anti-hero | `sn.charge_r` | `rz.knee_launch`, `hammer_drop`, `plate_ram`, `swing_elbow` chambers |

B's coil loads from its set into its deep coil over ticks 14 to 44 of the charge (full at 44). The stick keeps its direction's body (its key sets' `hold_w`), as its charge does in a brawl. B does not use a heavy's chamber: in the real picture the Protagonist's read as aiming a bow and the Anti-hero's as a wave.

**The Protagonist's toward stick** has its own pose, not `drive_palm`'s chamber, which read as drawing a bow when held: sunk and wound, the striking palm drawn back at the lower ribs with the elbow behind the back, the other hand in guard (the EP's pick, 2026-12-02). The brawl keeps the old chamber (`docs/animation/brawl-charged-release.md`). No other new poses. Reduced motion draws it at 60% with no tremble.

## Also in this park

The stick's crouch now stays down while the director holds him short of the stick's dwell (6 to 12): before, the body stood up in that gap. Only with `grabCharge` on.

## Checked

`anim_check` `_test_charge_plant`, on the real sim with the switch forced on, both fighters, B and the stick: the look comes on 4 to 12 ticks after the plant, 17 units or more off the stand, with the crouch held until then; a tap let go 2 ticks after the plant draws nothing; gone by tick 66 for a release at 60; with the switch off the bodies are bit for bit the same.

Not checked: play by a person; the look beside the reference build; the aura (VFX's).
