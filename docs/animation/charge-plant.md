# The charge planted in place, on the body (Animation, 2026-12-02)

For the grab-and-charges trial (`docs/design/grab-and-charges.md`, section 2d). Render only; the sim is read, never written. Behind `interrupts.json` `grabCharge.enabled`: off, the cue is never sent. `--no-plant-poses` is the before.

## What the player sees

1. B or the strike stick held in the mid band: the lunge's crouch, as today.
2. He plants (B at tick 10, the stick at 12; Encounter's `charge_plant`). **The crouch stays 4 ticks more**, the same 4 that Controls holds the pad's pulse (`delay_ticks`, checked against `SimHaptics.PLANT_LOOK_TICKS`).
3. **Then the charge, as a held start** (the table below), loading on the charge's clock and trembling once it is full. Full is the sim's word for each hand: B's flash (44), the stick at the top stage he can reach (stage 2, 28 ticks, at base power). Stages between them don't change the body.
4. Let go or taken into a brawl: it gives way over 6 ticks to whatever takes over. **Taken from him** (a stagger, a dodge, a guard, a burst, a grab): gone in 2 (`cut_ticks`).
5. His rival's exchange doesn't stop it: while the sim says he is still charging, he is drawn charging.

## A planted charge that a brawl takes in

The other way round: he is charging in the open and the rival starts a brawl.

- **The stick:** the brawl's charged chamber is up, whole, from the hand-over, through the short wind-up too, and the planted pose fades over it. It doesn't sag toward the quick blow on the way.
- **B:** **he stays in the planted pose** while B is down, and it goes as the blow comes. Handed in full, the brawl has nothing to draw (it never saw his wind-up: before this he stood idle holding a full charge). Handed in before full, it started the punch and pulled back into its own hold.
- **Either hand stays on its side.** The brawl names a blow's hand by its number in the string, and an even one is drawn mirrored; the charged blow keeps the side it was planted on.

`_test_charge_handin`: 24 hand-ins (both fighters, B and two stick directions, four seeds that hand in both full and before full).

## A charge that outlives its brawl

Encounter's `charge_plant` with source `carried` (B or the stick; the brawl ended around the held charge). It never stopped, so there is no 4-tick wait: he eases over 6 ticks from the brawl's last drawn pose into the planted one, on the side the brawl drew it. B's pose changes there (the heavy's wind-up into the held coil); the stick keeps its chamber. A charge already full keeps trembling.

A slow tap let go inside those 4 ticks shows no charge at all. (A carried charge has no wait.)

| | B | The stick, by its direction |
| :--- | :--- | :--- |
| Protagonist | the held coil `sn.charge_p` (the same as the charge held in place after a snap's taunt) | `pz.lifting_heave`, `plunge_blade`, `turning_edge` chambers; toward, its own `sn.charge_drive_p` |
| Anti-hero | `sn.charge_r` | `rz.knee_launch`, `hammer_drop`, `plate_ram`, `swing_elbow` chambers |

B's coil loads from its set into its deep coil over ticks 14 to 44 of the charge (full at 44). The stick keeps its direction's body (its key sets' `hold_w`), as its charge does in a brawl. B does not use a heavy's chamber: in the real picture the Protagonist's read as aiming a bow and the Anti-hero's as a wave.

**The Protagonist's toward stick** has its own pose, not `drive_palm`'s chamber, which read as drawing a bow when held: sunk and wound, the striking palm drawn back at the lower ribs with the elbow behind the back, the other hand in guard (the EP's pick, 2026-12-02). The brawl keeps the old chamber (`docs/animation/brawl-charged-release.md`). No other new poses. Reduced motion draws it at 60% with no tremble.

## Let go and closing in, and charging in the air (2026-12-14)

B let go from range flies at the rival with the loaded arm: arms and torso stay the charge's, the legs and hips are the flight's, and the pose is cut within 2 ticks of the sim's clock once the flight ends (the blow's hit-stop holds that clock, so on screen it can take longer). A charge held off the ground (more than the hover's off-ground height) keeps the arms and torso of the charge and takes the legs and hips from the hover under it, so he hangs instead of running on air. The tremble is added after the legs, so the hips do not carry it away.

## Also in this park

The stick's crouch now stays down while the director holds him short of the stick's dwell (6 to 12): before, the body stood up in that gap. Only with `grabCharge` on.

## Checked

`anim_check` `_test_charge_plant`, on the real sim with the switch forced on, both fighters, B and the stick: the look comes on 4 to 12 ticks after the plant, 17 units or more off the stand, with the crouch held until then; a tap let go 2 ticks after the plant draws nothing; gone by tick 66 for a release at 60; with the switch off the bodies are bit for bit the same.

`_test_charge_held` (2026-12-13): a carried charge goes from the brawl's pose to the planted one without straying, on the brawl's side, trembling; planted, both hands tremble at full; a stagger, a dodge or a guard removes it within 2 ticks; a release eases it away; the sim is unchanged by the drawing. The carried rows run only where the sim can carry the stick's charge.

`_test_charge_held`, the closing flight and the air (2026-12-14): let go at 66 from 5.5 body heights, the loaded hand moves 14 units or less over the flight and the charge is gone within 3 ticks of the sim's clock after arriving; held 220 units up, the feet are within 6 units of the flight's and the hands 8 or more from it. `_test_charge_plant` allows B let go at 60 until tick 90 (the stick still 74): the flight takes about 16 ticks.

Not checked: play by a person; the look beside the reference build; the aura (VFX's).
