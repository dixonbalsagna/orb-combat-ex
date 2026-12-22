# The launcher and energy in reach: originality screen

Owner: Legal and IP Compliance. 2026-10-06. Screens the 17 rows of "New looks for Legal: the launcher and energy in reach (slice C2t)" in `docs/combat/pending/movegen/review-sheet.md`, `c2t-content.md` (Combat, 1f865849) and `docs/design/brawl-second-pass.md` section 5b. From the written rows; nothing is drawn. A screen, not legal advice. Changes are in `movegen-banned.json`: `energy` e06 clarified and e08 (R1), `stacking` k05, `bannedSequences` s08.

## Verdicts

| # | Item | Verdict |
| :-- | :-- | :-- |
| 1 | Q1: the rival's lit fist for a bolt or a blast (rows 11, 14) | **Yes, allowed** (e06 clarified) |
| 2 | Q2: condition R1 | **Adopted as e08**, with two additions |
| 3 | The 8 point-blank bolts and 4 blasts (rows 1 to 10, 12, 13) | **Pass with R1**; the contact and the shot must be seen drawn |
| 4 | How each fighter lets one go (rows 15, 16) | **Pass** with conditions |
| 5 | The launcher (row 17) | **Pass**, no new shape |
| 6 | Q3: four vicious blows on one arm against s02 | **Allowed with a place rule (s08); the design itself is not cleared** |
| 7 | The flash rate | **Both limits are the same 3 a second; k05 counts them over the whole screen** |

## 1. Q1: the lit fist
**Yes.** e06 was not meant to ban it. The lit fist, the light on the plate and knuckle edges and never a ball round the fist, was cleared as one of the six energy hands and the 13 emitting strikes (RL-062), and a closed hand that emits is not banned by e02 or e06 as I wrote them for the open-palm blast. I re-worded **e06 to name three hands: open, blade, or the rival's lit fist with edge light only.** Combat may generate the lit-fist bolt and blast. Conditions: shoulder height or lower, never at the face, the shot leaving the knuckles at contact as a thin edge or short cone. (Design point for Combat: rows 8 and the bolt 2 give the rival an open palm; he has none as a strike hand, though the open palm is a cleared energy hand.)

## 2. Q2: R1
Adopted as **e08**. Two additions: **the blade hand is a flat blade, never a pointed finger or two fingers** (row 16 has the light "running off the fingertips", which must read as a thin edge off a flat hand, e03), and **the lit-fist hand is allowed** under Q1. Everything else in R1 stands: lit as a thin edge before it lands, the shot a thin edge or short cone, a rim of each body's colour on the near side and never a flash over the whole body, never at the face, a changed piece on every mashed blow, at most one full flash in 20 ticks, and the blast's 12-tick wind-up a held pose with a thin ring or edge at the palm (h05, k03).

## 3. The 8 bolts and 4 blasts
Pass. A palm set on the chest or gut with a short cone is a close-range palm shot, a staple, and it is one hand, shoulder height or lower, never both palms, never cupped, never at the hip. The four bolts differ in hand or release, which satisfies e05 and e06 (no pumping one hand). Conditions: no scream and no repeated shouted syllable (f03); the Protagonist's heel-of-the-palm placement is "placed, never swung". **Must be seen drawn:** the contact of a thrust, a flick and a sweep, the cone and the rim, and a mashed run of bolts (VFX is building it).

## 4. The two manners
- **The Protagonist (row 15):** pass. The palm set on one point and a short cone that moves him; never at the face.
- **The rival (row 16):** pass. A blade hand driven in with the plate behind it and the light along the plate's edge: a thin edge, a flat hand, no pointed finger.

## 5. The launcher
Pass, no new shape. A heavy thrown on half of B's wind-up at a staggered rival, tell cut to its last third and the drive whole. It is judged as a held pose of 14 ticks (h05) and by its drive's conditions. A spin or a leap is never thrown this way, which keeps b04 and L1 intact. The mediums borrowed into the launcher's pool were screened as mediums.

## 6. Q3: vicious blows on one arm
**s02 stands and is applied by place.** An arm has one place only because the grammar's targets are coarse. Split it for this purpose into **shoulder, elbow and wrist,** with two blows at most running to one place, and the head, core and legs as two places each (head and jaw, chest and gut, legs and shins). Four taps on a region then alternate places (**s08**). The wound-looks (the heel of the palm into the elbow joint, a blade hand inside the wrist, a plate ground down the arm) can be assigned a sub-place by Animation. Further conditions: vicious blows are **strikes, never a grip on the throat, hair or tail, never a clawed hand on the face**; the four-fingertip jab under the ribs is a flat blade hand (b10); f03 holds across the taps.
**Correction 2026-10-06:** Orb has since confirmed vicious blows inside the clinch (docs/ep/vision.md, last section), and the launch pair's plan has no bite, gouge or claw, so the rating question does not arise for them and stays open for the Cyborg (settled 2026-10-31, RL-220); s08 applies and I screen the poses when they exist. The next two sentences are as first written. **This did not clear the poses.** The plan has no bite, gouge or claw for the launch pair, which is right. Orb has not confirmed vicious blows in a clinch, and the **rating question stays open** (the wounds system and a held fighter taking up to four blows are exactly what the questionnaires ask about). I will screen the poses when the design is confirmed.

## 7. The flash rate
Game Design's hard limit (three full flashes a second) and Combat's (one in 20 ticks, which is three a second) are the same ceiling, and it is the standard one for photosensitivity (no more than three flashes in any one second). **k05** makes it explicit: **counted over the whole screen**, both fighters and every effect together, each flash small (a thin edge or short cone), **none red**, a reduced-motion setting that halves the rate. What I need to see: a recorded **3-second mashed sequence of point-blank bolts by both fighters at once** on the real build, with a flash count taken from the recording (a flash analysis, an accessibility check rather than a legal one). I cannot run that analysis myself; if it shows more than three, VFX drops sparks to the hand for the rest as planned. A person with photosensitivity should not be the test.

## 8. Drawn (2026-10-06): the six nudges closed, and the twelve energy pieces

**The six nudges: closed, all pass.** The new sheets show the follow at 3, 6 and 10 ticks after contact with the striking hand lowered (plate, hook and elbow heave: the forearm across his centre; hammer: the arm bent forward at head height; blade jaw: the striking arm low and forward, the lead hand back at his head as a guard, nothing crossed); and `pu.su_ball_heave` with the hands at different depths and heights in the load. Animation's numbers (no hand above 73 by 6 ticks after contact; the solve fix for the dummy's head; `anim_check` failing above 76 at 6 ticks) are accepted. One watch: the ball heave's reaching hand in the load frames at 12 and 6 ticks out is near head height; the h05 lint (nothing above 80 before the last 6 ticks) settles it.

**Energy in reach, per piece** (poses only; no light is drawn yet, so e08, k03 and k05 are still to be seen with VFX's cone, rim and flash):

| Piece | Verdict |
| :-- | :-- |
| `pk.bolt_thrust`, `pk.bolt_flat`, `pk.bolt_flick`, `pk.bolt_sweep` | **Pass.** One arm, the hand set on the chest or the belly, the other hand open in guard; shoulder height or lower; no hip, no cupped hand, no two-hand chamber |
| `pk.blast_chest`, `pk.blast_gut` | **Pass.** The 12-tick gather keeps both forearms low and forward and apart; h05 judges it on the solve |
| `rk.bolt_blade`, `rk.bolt_fist`, `rk.bolt_flick`, `rk.blast_chest`, `rk.blast_gut` | **Pass.** One arm, a blade hand or the fist (the lit edge to come), the other hand open |
| `rk.bolt_sweep` | **Nudge.** At the closing distance the sweeping forearm crosses at the Protagonist's neck line and the two heads overlap. The hand lands on the chest below the collar, and the bodies keep a hand's width between the heads (e09) |
| `pk.run` | **Nudge.** Five different bolts at 6-tick gaps, but the frames show the same arm each time in nearly the same pose. A mashed run must read as varied on screen (e09), not only in data |
| `rk.run` | **Nudge.** Same as `pk.run`, and the rival closes on the dummy until the heads touch: fix the spacing |

**Animation's flag, ruled:** a 2-tick flick and sweep that differ only in a tell barely on screen are the reason for e09. A mashed run of one arm landing near-identical blows is the pumping-hand barrage image, so the run must visibly differ: different paths (a line, an outward arc, an inward arc), the free arm taking a bolt now and then, and an irregular order, never a regular left-right pump. The rival's headroom problem (the bodies overlap) is the same fix.
