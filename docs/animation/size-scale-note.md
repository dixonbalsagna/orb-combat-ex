# Can a fighter change size? The drawn side (Animation, 2026-11-30)

From reading the code; nothing was run. The numbers are estimates until a check measures them.

**Uniform scale: yes, with work. Start with a top of 1.15; grabs between sizes need work past a 10% difference.**

- **Joint limits and poses: unchanged at any scale.** Limits are angles; poses are rotations and offsets in the body's own units. One bake serves every size, and IK works in those units.
- **Ground contact:** scaled from the feet, a body stays on flat ground exactly. On slopes and in the walk, our code mixes world and body units: the terrain read must be converted and the stride (`ground_motion.json`, 64) multiplied by the scale, or the feet skate and miss the 8 units.
- **Reaching the other body:** the grip and the contact solve (`anim_fighter.gd`, `_grip_one`, `_contact_one`) place the partner's points as if both were size 1. Both need the two scales.
- **Others' parts to convert:** sockets for beams and effects, aura and badge sizes, outline width, camera framing.

**What breaks first** (the sim spaces every pair alike: a body is 75 units there, striking distance 58):

1. **The tie-up.** Both hands are solved onto the partner to within 3 units, which holds only while the two stand 28 to 38 apart; at 40 they already miss by 4. Expect gaps or arms through the body beyond about a 10% difference.
2. **Throws.** Authored for equal bodies, and the sim carries the thrown one: a big body lifted by a small one passes through its head and shoulders.
3. **Strikes.** The solve can pull the body back (20) or step it in (22), so length is mostly absorbed. Height is not: at 25% difference, a head blow aims about 17 units high or low.
4. **Two big fighters** overlap at the sim's spacing, even though they match each other.

**Size as a build number** (longer reach in the fight, not just on screen) is a different job: the sim's spacing, hit sizes and water depth would all scale, which is Simulation's, Encounter's and balance's.

**Non-uniform scale (longer limbs): out for now.** Angles would stay legal, but hands and feet would land elsewhere, so each proportion needs its own bake, foot placement and grab checks. To read as "bigger" without it, thicken the limbs and torso (mesh only, joints unmoved): Art's and Rendering's.

**Diminishing returns** suit this: for example 1.00, 1.06, 1.10, 1.13, 1.15 over five forms.

**Before promising it:** one trial (a scale value on one fighter, the conversions above) with the feet, grip and contact rows run at 0.9, 1.15 and 1.3.
