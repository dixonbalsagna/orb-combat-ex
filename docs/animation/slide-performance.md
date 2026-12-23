# The slide, performed

Animation, 2026-12-22. For the fortnight's first milestone: a throw along a folded range that ends in a slide Orb likes. The grounds are in `skids-by-ground.md`; this is the body's performance. Paper and pose data; nothing run. **Only the pose differs: how far and how fast the body slides, whether it bounces, and when control returns stay the sim's.**

## What makes it good

A skid today is one shape held while the ground goes by. A good one is **a fight the body is having with the ground**, readable from the side at fight distance:

1. **The first touch is one clear shape**, held long enough to see (6 ticks; a tick is one sim step, 60 a second).
2. **Heavy ends arrive late.** Fists and boots lag the body, then overtake it. A trailing limb **catches**, stays behind, and whips free.
3. **Something is tried and fails, then something works.** Without the failure the recovery is just a pose change.
4. **The silhouette climbs**: flat, then a hand down, then a knee, then up. The climb starts while the ground is still moving.
5. **The long cloth finishes last**: it streams behind, and when the body stops it swings on past and settles.

## The reference slide

A tier 3 knock-back on bare rock, 3,000 units a second at first touch, thrown backwards (on the back, boots toward the foe). From the sim's numbers:

| Ticks | The sim | Speed |
| :--- | :--- | :--- |
| 0 to 14 | first touch, and at tier 3 one ground bounce if the angle is steep | 3,000 |
| 14 to 64 | skid | 3,000 down to 600 |
| 64 to 104 | tumble | 600 down to 60 |
| 104 to 125 | down (21 ticks, 0.35 s: `sim/world/slide.gd` RECOVER), then free | 0 |

About 20 body heights. **Beats are keyed to the speed, not the tick**, so a shorter or longer slide plays the same story. Ticks below are for this one.

**The try that works waits for 900 units a second** (22 December, after Camera's framing, `docs/camera/slide-framing.md`): a long slide's close picture only arrives once the body has slowed, so it is seen at about 90 pixels and growing, not at 77. At 400 the brace becomes the ride, still low; the body comes up only when the sim lets it. Sums on smooth ground, soil, rock and downhill: it starts at 865 to 900 at tiers 2 to 4 and about 770 at tier 1 (the pose before it ends late there), and it is reached 19 to 29 ticks before the body stops. Hops and crests are not in those sums. This is proud as built; heavy and reckless take the same speed when they are built.

**Seen in the game** (22 December, mountain ground, tier 3): the ground does not give one long skid. The body hops: a touch of a few ticks, a hop of 10 to 25, another touch. So **the hops carry beats**. The first hop is the turn (upright in the air, arms wide, one knee up), and a hop that takes the body out of the stand is the pitch. The ground beats (flat, stand, sprawl, claw) count only time on the ground, a held hit-stop included, because the eye has had it. A landing puts its new shape on at once, and a landing that arrives under 900 goes straight to the brace; a brace reached while he is already on the ground comes over ten ticks, the hips lifted as the legs come through, because at once it was a jump and the leading foot passed under the ground. A bounce of 6 ticks or fewer still counts as ground: fading the pose out for it threw the body upright for a single frame. A knock-down that arrives early still gets the hand-down brace before the body stands.

**The real throw** (22 December, Combat's throw along the ground on World's trench, tiers 2 to 4) is one long skid instead: no hops. So the beats run on the ground, and the fall holds for ten ticks (`pitch_ticks`), which leaves it whole on screen for about five. The body rolls under it as it slows; the beat takes the flight's own lean out whole, its shift included, or the figure hangs in the air.

On folded rock the beds stand in waves: every crest is a **jolt** (a 3-unit kick of the hips and one limb thrown, 8 ticks) and every trough swallows a heel. `art/concepts/broken-ground/rock-kinds.png`.

**The short slide** (the commonest in a match) has one shape of its own: down on one knee, chin up, hands low and open. He gives the ground a knee and nothing else, and takes the stop's knee and hand when he stops. **The failed try falls on a real crest** under the leading heel, never on a clock tick.

Proud is written as off parks: `pending/slide-performance/README.md`.

The three stills are sketched in `art/animation/review/slide/three-stills.png` (flat drawings, not the game; kept out of commits).

## One: heavy (he wears the ground down)

He does not fight the fall. He makes himself bigger and lets the rock pay.

| Tick | Speed | Beat |
| ---: | :--- | :--- |
| 0 | 3,000 | shoulders and fists hit together, chin tucked, boots high and apart |
| 6 | | **bounce:** he does not open up; drops the near shoulder and meets the ground again on it. **No bounce:** straight to the next |
| 14 | 2,800 | boots come down late and slam; both heels in |
| 22 | 2,400 | **the try:** one fist punched into the rock at his side. It skips out, the arm is flung up over his head |
| 36 | 1,700 | the flung fist comes back round, heavy, and drags |
| 46 | 1,200 | **the one that works:** rolls onto the dragging side, buries the forearm to the elbow |
| 64 | 600 | **get-up starts:** the other knee swings under him while the arm still ploughs |
| 84 | 250 | on one knee and one fist, sliding, head still down |
| 104 | stop | the head comes up, looking at the foe. The cloth swings past him |
| 125 | | stands, shoulders first, rolls the neck |

**The still (tick 84):** low and wide, one fist buried at the head of a long furrow, the other boot flat, chin up through the hair, cloth arching over him.

## Two: proud (he refuses to be seen on his back)

| Tick | Speed | Beat |
| ---: | :--- | :--- |
| 0 | 3,000 | flat on the upper back, arms flung, the one ugly moment |
| 6 | | **bounce:** uses it: snaps the legs under and turns to come down front-on. **No bounce:** a hard arch off the ground to turn |
| 14 | 2,800 | lands on boots and one hand, too fast |
| 20 | 2,500 | **the try:** stands up into the slide, one hand out, as if to stop by will. A crest takes a heel; he pitches over |
| 30 | 2,000 | down on a hip and elbow, legs thrown past him, and there he stays while the ground takes the speed |
| 56 | 900 | **the one that works:** swings the legs round into the brace: low and wide, one leg dug out far toward the travel, the other bent under, a hand dragging on the side he came from, the free arm up, the head up to the thrower |
| 76 | 400 | **the ride:** the same stance on both boots, no steps, sinking as the speed goes |
| 104 | stop | down on a knee and a hand, the other hand back at the heap, for as long as the sim holds him (0.35 s after a slide) |
| 125 | | up. Flicks grit from one shoulder; the cloth arrives after |

**The still (tick 60):** low and wide: one long leg dug out ahead of the travel, the other bent under, a hand on the ground behind, the face level on the foe, the cloth a flat line toward the foe.

**The body shows the speed until it stops.** While the ground is still being torn open it stays low with both feet dug in; nobody strolls out of a slide (the EP's read of the first real throw, 22 December, replacing the ride out standing).

**Switches.** Off. `data/anim/slide.json` `enabled` (the performed slide) and `tumbleBrace` (the brace of a skid that turns into a tumble), one trial row each (`slide_proud`, `tumble_brace`; either is of use alone). `--slide-proud` and `--tumble-brace` turn one on over the data; `--no-slide-proud` and `--no-tumble-brace` keep the data from doing it.

## Three: reckless (he enjoys it, or looks like it)

| Tick | Speed | Beat |
| ---: | :--- | :--- |
| 0 | 3,000 | lands on the shoulders, legs already whipping over |
| 6 | | **bounce:** a full backward turn in the air, arms wide. **No bounce:** a hard backward roll on the ground |
| 14 | 2,800 | comes down sitting, boots first, riding on the seat and one hand |
| 24 | 2,300 | **the try:** digs both heels in at once. Too hard: flipped forward onto his face |
| 36 | 1,700 | chest down, one arm caught under, dragged; it rips free and throws him half over |
| 46 | 1,200 | **the one that works:** slaps a hand down, cartwheels round it onto his boots, sliding sideways on, knees deep |
| 64 | 600 | **get-up starts:** springs up into a spin, on one boot |
| 104 | stop | ends in a loose guard, weight bouncing, grinning head tilt. The cloth wraps round him and unwinds |

**The still (tick 10 or 50):** upside down or side-on in mid cartwheel, one hand on the rock, all four limbs out, cloth making a circle.

## Beaten, and furious

Read from: `docs/design/rulings-2026-12-22.md` section 1 (Game Design). Beaten is a third or less of the fight left in the body (`SimWounds.vitality`); furious is half or less left at tier 3 or over with 60 energy or more; both at once shows furious. Read once as the slide starts and held to its end; a broken limb still trails; it picks a look, never a number, and frees nobody early.

| | Beaten | Furious |
| :--- | :--- | :--- |
| First touch | looser, the head knocks back, a second smaller hit of the skull | tighter, teeth, fists stay closed |
| The try | weaker: the hand only brushes and folds | bigger: it tears a slab-sized gouge and the arm takes the jolt |
| The one that works | does not fully work: a second catch is needed, 12 ticks late | earlier by 10 ticks |
| Get-up | starts only at the stop; to one knee, stays there, breathing | starts earlier and looks faster, leaning at the foe, without leaving the spot |
| End | heavy: on a knee. Proud: standing but holding the ribs. Reckless: sits, shakes head, then up | heavy: stamps once. Proud: does not dust off. Reckless: no grin |
| Hurt arm | it trails and is never used to brake | the same: rage does not mend it |

The beaten versions must still end inside the sim's 21 ticks of down after a slide (45 is an ordinary knock-down): they look slower by starting later, not by taking control away longer.

**Room left for the dig-in** (`rulings-2026-12-22.md` section 7, built after the milestone): with LT held the first try to stop works and the fighter ends on their feet with no time down. For proud that is flat, turn, stand, and straight into a ride out on his feet (a shape still to draw); the failed try and the claw are what holding LT buys off.

## Poses

| Version | New | Reused |
| :--- | :--- | :--- |
| Proud | 10: `sp.flat`, `sp.turn`, `sp.stand`, `sp.pitch`, `sp.sprawl`, `sp.claw` (the brace), `sp.ride`, `sp.ride_mid`, `sp.ride_low`, `sp.stop`; `sp.short` for the short slide (first sketches: `pending/slide-performance/`) | `gc.lip_launch` for the arch, `gc.getup_quick.rise`, the stance |
| Heavy | 5: `hv.shoulder`, `hv.fist_skip`, `hv.plough_elbow`, `hv.knee_fist`, `hv.look_up` | `skid.back`, `gc.getup_slow.kneel` and `rise` |
| Reckless | 7: seat ride, face drag, arm caught, cartwheel (2), spin up, loose end | `gc.tech_flip.*` for the turn |
| Beaten and furious | 0: timing, weights and the two end poses above (2) | |

## Build first: proud

It has the clearest story to read from the side (flat, stands and fails, braces, rides it low to the stop), so it tells us soonest whether Orb likes a performed slide at all. Heavy is cheaper and second; it mostly re-times and re-weights what exists. Reckless is last: it turns the whole body over while sliding and needs the most care not to fight the sim's own roll.

**What it needs from others**
- **Nothing from Simulation** to draw it: speed, `f.slide`, `f.tumbleT`, the `land` and `bounce` events and hit points are there.
- The tumble brace fix (start from `f.tumbleT`) comes with it.
- VFX: the furrow and grit from the hand and the boots, not from the middle of the body, and a slab thrown at the failed try.
- Audio: the scrape, the catch, the rip free.

**Risks, said now**
- **Standing up while the sim still says "sliding"** can look like floating where the ground dips. It needs the feet placed on their ground (park 2 of `feet-on-broken-ground.md`).
- **Cloth:** today's cloth hangs from the back, bends one way and does not touch the legs. It will stream and overshoot, but a long one will pass through a kneeling leg.
- **A short slide** (under about 40 ticks) has no room for try-and-work: it plays the first touch and the rise only.
- A clawing hand cannot be truly pinned to one spot on the ground; it is posed trailing.
