# The gravity well: Game Design's reading

Owner: Game Design. 2026-11-08, on the stand-in's packet (`docs/ep/proposals/gravity-well.html`, committed) and Orb's order of 21:52 (`docs/ep/vision.md`). **The packet's diagnosis holds.** Its plan fits the rulings, and its rules for control are the right shape. Below: Orb's question 2, the seven calls the packet asks of me, and the numbers that make it true. First values, as data.

## Orb's question 2: should your stick move just your own fighter, and can you walk away alone?

**I support it. Put it to Orb with this shape: yes to your stick moving just you, and yes to leaving alone, at a walk.**

| | Today (Orb's 10-06 rule) | Proposed |
| :--- | :--- | :--- |
| **The left stick in a brawl** | Moves the pair's centre at 0.4 of flight speed, carrying the rival along | **Moves your own fighter, at your own walking speed.** The brawl's magnet keeps him at striking distance only within Rule 2's cap (a quarter of flight speed), and **never against his held stick.** If you both push the same way the brawl moves; if you oppose, it's a tug and nobody wades |
| **Walking out** | Only when both sticks push apart; alone you pay the escape's 15 ki | **Alone, at a walk, for no energy.** You back out at your walking speed with his draw on you. **His blows still land while you're in reach,** so leaving mid-string costs you the hits you take on the way out, and he can follow flat out with LT. **The escape** (LT + away, 15 ki) **stays the fast, safe exit** |

- **Why:** in Orb's Sunday match, there were 32 brawl starts, and among their endings one paid exit ("left") and one idle ending, with no free walk-outs (corrected 2026-11-14 from "27 brawls, 0 walk-outs"; `docs/qa/runs/1931a0f8/`), and "we weren't in control of our fighter". Moving both bodies at 0.4 makes every step feel like wading. Your stick should move you.
- **What it keeps:** the magnet, because brawls still hold together while both want them to, and a pressing player can't be walked away from for nothing. Leaving costs **exposure, not a cap:** soft costs over caps, and pillar 3's gamble, since he can chase.
- **What it changes:** `brawl-second-pass.md` §1 (the centre) and my withdrawn one-sided walk-out. Both are reversed only if Orb says yes.
- **QA's rows:** brawl press-to-motion at most 2 ticks; walk-outs a match 1 to 4 with a human; the leaver takes at least one blow on the way out in at least half of walk-outs against a pressing rival, so leaving is never free of risk.

## The seven calls

| # | The packet asks | Ruling |
| ---: | :--- | :--- |
| 1 | **The first values** | **Accepted, with two changes:** <br>- the edge pulse comes **at most once every 2 s** a pair, so a fight on an edge doesn't buzz; <br>- **the snap flies at flat out for his level,** the same as LT, and keeps the cell's own contact timing once there. <br>Everything else stands: well 12.5 bh, edge 3 bh, tier step 0.1, heft exponent 0.5, charge +25%, cap 20 bh, floor 4.5 bh, draw cap 0.25 of flight speed, half draw on a leaver. Numbers below |
| 2 | **The LT option** (×1.35 and full by tick 6 inside a well) | **Build it behind its switch, off.** Ruling (c) fixes the cause Orb named. Orb plays (c) first, and tries the option only if close-range LT still feels slow. It also turns on the kick's overspeed, which Orb asked to keep off |
| 3 | **Flight strikes' fixed time** (10 to 18 ticks at any gap) | **Leave the time.** The tell is the move's identity and the counter's read. Up close the brawl's 2-tick lights are the fast option. **One change: the tell no longer zeroes his velocity.** A fighter sprinting into a flight strike carries his speed through the tell, toward the target, and the path starts where the tell ends. "Stops dead" is exactly the loss of control Orb felt. The 4-tick travel floor stays, as a rule of readability (formerly RL-076, now the creative rulebook's) |
| 4 | **A cap on held presses,** once increment 0 has measured | **The rule now, the number after measuring:** a held press waits **for the blow in hand plus 20 ticks** (the face queue's 20), so one behind his own B's 28-tick wind-up waits up to 48. Past that, it's refused with a word. **Held flicks keep their own rule** (90 ticks through stuns and his planned exchanges, 20 after a knock-back; `gauntlet-plan.md` §5). The 600-tick backstop goes. If increment 0 shows deliberate presses waiting longer than this, Encounter brings me the rows |
| 5 | **Close presses against stance 2 or 3** | **Yes: they're brawl blows.** The defender's stance shapes the brawl's answer: defensive guards more, evasive slips and gives ground inside the brawl. **It's never a locked set piece.** A set piece comes only from a press of the defender's own (a parry, a dodge he pressed) or from one the attacker chose. That's the "Locked" at the top of Orb's ledger, gone |
| 6 | **X and Y in a held sprint** | **They stay the band's press.** Past the take-back's 4 ticks, a face press is its own blow (ruled). Inside his well it snaps in, and outside it's the far tap (a taunt, or a charge on a hold). **B or a flick at flat out is the long strike** (row 3) |
| 7 | **The defender's stick in a rival's set piece,** outside hit-stop | **Live, except where he's held.** He moves at his own speed: that's how he gets out of a flight strike's path. **Not live** while he's held (a grapple's catch, where his stick feeds the tech instead), in a finisher, or in a knock-back or launch, where the air brake is his control |

## The numbers that make it true

| | Value | How it relates |
| :--- | :--- | :--- |
| **Well radius** | `12.5 bh × √(heft/100) × (1 + 0.1 × (tier − 1)) × (1 + 0.25 × charge)`, held between **4.5 and 20 bh** | 12.5 bh (about 940 units) is today's middle band's edge. 4.5 is the brawl's `breakBh`. 20 bh (1,500) is today's `BOOST_NEAR`, which closes the dead zone between 12.5 and 20 |
| **Edge band** | 3 bh past his well | A tap snaps, a hold charges, and flat out + B or a flick is the long strike |
| **The draw** | At most **0.25 of free flight speed** (about 107 a second at base), falling off toward the edge (about 43 at 10 bh). Half on a fighter holding away. **Never against a held stick** past the cap | Gentle on purpose. What you see "drawn together" is the snap |
| **The magnet** (the brawl, within 4.5 bh) | Holds striking distance at up to 0.5 bh a second (as today), now **inside Rule 2's cap** and never against a held stick. With question 2 yes, it holds you to him; it doesn't drive him | Brawls stay magnetic. The stick still wins |
| **The snap** | The attacker flies in **flat out for his level** (5,000 a second at base, 11,525 at maximum), then the cell's contact tick. The defender is drawn to meet it only within the draw's cap, and not at all while he holds away or guards | Today's middle-band lunge is 4,000. The snap matches LT, so pressing in and flying in feel like one speed |
| **Flight strikes** | **Range: to the edge of the defender's well** (12.5 bh at base, up to 20), **not a fixed 12.5.** The distance price rises from 3 bh to that edge | Inside his well, LT + a face button is the flight strike. Outside it, flat out + B or a flick is the long strike. No dead band between them |
| **The stick** | A full hold sends anywhere (`slam-and-pace.md`). A quick flick inside his well snaps in and lands as a light (the range flick's 8.6). In the brawl it's the stick's own medium (21.4) | As ruled. The well only decides whether the flick snaps |
| **LT** | Flat out at any range, ruling (c). The packet's model meets it: 0.25, 0.65 and 1.25 s from 1,000, 3,000 and 6,000 | The option (call 2) stays off |
| **`apartReach`** (4,000 units, `swing.json`) | **Unchanged and unrelated.** It's the camera's two-fights-on-one-line rest. A well (at most 1,500) always sits inside it | In 2v2, wells are read per rival (the deepest one), draws sum under one cap, and teammates don't draw each other |

## Orb's other two questions, my view for the EP

- **Question 3, a transformed well pulling an untransformed fighter into snap range:** **support.** It's the rule of cool: the big one's presence reaches further. The small one isn't carried, only able to snap in from further off. The big one keeps the long game.
- **Question 4, showing the well in the world:** **not first.** The edge pulse and sound go first. If Orb's play says the edge is an invisible cliff (the packet's one open risk), VFX tries dust drawn along the ground toward a big well, never on fighters, behind the look gate.

## What can run tonight

- **Increment 0 (measure), increment 1 (LT, ruling (c)) and increment 2 (control):** yes, with calls 3, 4 and 5 above folded into increment 2.
- **The own-body stick and the lone walk-out** wait for Orb's yes on question 2. They ride behind their own switch in increment 2, so the answer only turns them on.

## Spike S2's five rulings (2026-11-14, on the stand-in's `docs/ep/proposals/gravity-well-trial-design.html` §2)

Orb's standing words govern all five: "KEEP WORKSHOPPING, PLAYER AGENCY MUST BE RESPECTED".

| # | The trial proposes | Ruling | Reason |
| ---: | :--- | :--- | :--- |
| 1 | **The snap flies at the faster of today's lunge (4,000) and flat out for the level** | **Yes.** It replaces call 1's "flat out for his level" | A snap must never be slower than the lunge it replaces. At tier 1 it's exactly today's lunge, so nothing changes in feel at base, and it rises with tier (about 4,640, 6,090 and 8,070), so power has weight. The 3 bh a tick ceiling stays |
| 2 | **The draw acts only in silence:** stick at rest, hands off, and never after a knock-back until the fighter's own next input | **Yes, as the default and my recommendation.** My capped draw stays as the trial's comparison arm, and the trial carries both | A draw that acts while you hold the stick, however gentle, is a force you didn't choose. That's Orb's "weren't in control" and "confused as to why their character just started turning on their own". In silence it can never fight the player. The knock-back clause is Orb's own 10-05 answer: the re-close is always a player's move |
| 3 | **Walking out alone against a pressing rival:** clear on the third blow that reaches a fighter holding away | **Yes, 3 as a first value.** Blows landed or guarded count. **A stun or stagger pauses the walk without resetting the count,** and letting go of away resets it | That's "exposure, not a cap" with a number: the leaver pays in hits, and lights can never hold someone who wants out forever (Orb, 10-02: a way out of any situation at some risk). "One stun a string" already stops a stick player from pinning him with stuns. **Lever:** 2 or 4, on QA's rows and Orb's feel. The energy-paid escape stays the fast, clean exit |
| 4 | **Bodies are solid in the new mode:** walking into the rival stops you, and nobody's stick moves the other player | **Yes** | "Nobody's stick moves the other player" is the agency rule in plain form. Shoving with your stick would be the old centre-nudge coming back another way. **Pressing the fight into the city** (Orb, 11-06) stays the job of blows: each blow steps its thrower in, the stick's strikes carry 1 to 4 bh, and there's the wall push. Not leaning |
| 5 | **A swollen well only helps the rival reach you; `chargeGrow` can be 0** | **Keep 0.25 for the trial, with 0 as the lever** | It's the dare Orb read ("power up at your peril" inside a well), and it matches Orb's picture that charges belong outside the well: charging close in needs more distance. The edge moves only when a charge starts or stops, so it can be seen. **A beam's gather has its own armour against lights,** so the dare mostly bites the plain power-up. **QA reads** charges started a minute and the share interrupted. If charging falls below half today's rate, `chargeGrow` goes to 0 |

**For the trial's report:** these five come with Orb's question on whose stick moves whom (`workshop-six.md` item 6), asked after S2's clip.

## Research's three questions (2026-12-01, A3; `docs/research/gravity-well-prior-art.md`)

Paper only, working ahead. "(G)" is a first value. "Golden" marks a change that moves the sim and goes in a golden window when the trial is built.

### 1. The snap follows drift, not a deliberate slip

**Ruling: capped homing.** The snap aims at where he is, not where he was, but it follows at most **1.5 bh** of his movement over its flight (G, golden: `well.snap.trackMax`). And **a deliberate slip commits it:** if he dodges (his evasive press) or presses LT during the snap, it flies on to the point it had reached and stops following.

- **Why:** a press is a blow (`melee-press-feel.md`). A snap that misses a fighter drifting at plain speed reads as a dropped input, not a read. At base flight speed (about 428 a second) he drifts 1.3 bh over a 12.5 bh snap, and 1.5 covers that. A fighter who acts to get out does get out. That's call 7's "he moves at his own speed" turned into a choice, and it's the genre's agency lever.
- **Power has weight:** a faster snap leaves him less time to drift, so it's harder to slip at higher tiers (tier 4 crosses 20 bh in 11 ticks), with no new number.
- **At the edge** (20 bh, 23 ticks at base), a fighter flying away at plain speed drifts about 2.2 bh and slips by about 0.7. The edge snap is the gamble, and LT or the long strike is the answer there.
- **Rows:** snaps that miss a defender who made no dodge or LT, under 10%; snaps slipped by a dodge or LT, reported by level and tier.

### 2. A press with the stick held away doesn't snap

**Ruling: the stick decides, not the facing.** While the stick is held away from him (the same "holding away" that the walk-out reads), a press inside his well doesn't snap. It plays as the far tap does outside the well (call 6). With the stick at rest or toward him, a press snaps whichever way he faces, and turns him to do it, because that's what the press asks for.

- **Why:** a press that turns a fighter round while its player is steering away is the other half of Orb's "started turning on their own" (the draw was the first, ruled in S2's ruling 2). Prior art's cone does the same job. Our fighters fly at any bearing, and facing flips often, so the stick is the readable test. It's what the player is telling us, not which way the drawing points.
- **Golden:** a rule, with no new number. It changes the sim only for presses with the stick held away.
- **Row:** a press with the stick held away never turns its fighter (0 cases); snaps a minute otherwise unchanged within noise.

### 3. A draw-0 arm in the trial: yes

**A third arm, beside the trial's two** (the draw in silence, the default, and my capped draw, the comparison): the draw at 0. It's one number and a probe switch, not a golden change.

- **What it answers:** prior art says gravity on a body its player didn't steer does poorly, and that what reads as "drawn together" is the snap. If the snap alone holds fights together, the draw goes.
- **Pre-set:** if draw 0 holds fights within 10% of the draw in silence (time inside the well a minute, and re-closes by press a minute), **the draw goes to 0** and the trial's default drops it. That's the simplest rule, and no body moves that its player didn't steer. If draw 0 falls short by more, the draw in silence stays.
- **Orb plays draw 0 as well,** since feel decides it as much as the rows.

### Is the well for main? (2026-12-01, Encounter's snap-rules question)

**Yes.** It's Orb's own mechanic ("a gravity well where fighters... are drawn together and attacks tend to snap them towards each other", 2026-11-08; "I need this as an underlying mechanic", `docs/ep/vision.md`). S2's scratch patches were the spike, never meant to land. Main gets its own build.

- **Behind a switch, off on main,** like the beam trial, and on in Orb's build once he has played it. Which draw is the default waits on the trial's three arms (the draw in silence, my capped draw, draw 0).
- **Build order:**
  1. **Simulation:** `SimWell` and `well.json`: the well, the edge, the tier and heft steps, the charge growth, the draw with its three arms. Owns the numbers in "The numbers that make it true".
  2. **Encounter, on top:** the snap and its rules, which are the speed (S2 ruling 1), `trackMax`, the slip that commits it, the stick-away rule and the far tap.
  3. **QA:** the rows above, by arm.
- **Through the EP's brief** in whichever sprint the EP picks. It doesn't need me first: these rulings are its spec.

### Encounter's snap-rules spec: three answers (2026-12-01, `docs/director/snap-rules-spec.md`)

1. **A miss: yes, the approach drops.** At the engage, if he's further than `engageBh` + `snap.missSlackBh`, no exchange starts. It's fed ("the snap missed") and cued with `snap_miss` for Animation, VFX and Audio: an overshoot and a brake, read on the attacker's body, never a marker. **No new punish window.** The defender's reward is the slip itself: he's out, and he moves first. The attacker's cost is the flight he spent.
   - **`missSlackBh` 0.5 (G, golden), not 1.0.** It's contact tolerance, not a second tracking budget. With `trackMax` 1.5, a slack of 1.0 would catch the edge snap's plain-speed slip (about 0.7 bh past), and that's meant to be the gamble. Drift is the tracking's job.
2. **Held away against a taunting rival: yes.** The press doesn't meet and plays his far kit. No mutual rush, so the stick-away row holds without exceptions.
3. **Held past the taunt's window: amended. The stick decides here too.** The hold becomes the charge, but **it flies in only if the stick is at rest or toward him when it goes.** Held away, it charges in place and doesn't turn him. So it needs no separate line: the stick-away row stays "0 cases", with no exceptions. A player who holds the button *and* steers away has told us both things, and the stick says which way.

### The snap's miss rate, measured (2026-12-02, Encounter's park, `docs/director/runs/05df7d02/snap/`)

With QA's five trial switches on, misses with no dodge or LT press were 10.5, 9.1 and 12.1% (32 of 307). All 32 came after the homing hit its 1.5 bh cap.

**Ruling: the row counts deliberate escapes as slips. No snap number moves. One fix to the computer.**
- **15 of the 32 were escapes the row didn't count:** 10 defenders already flying flat out (LT held from before the snap) and 5 on a flee run. Both are choices to leave, made with the stick and the trigger. A snap that misses them is the system working.
- **The row now reads:** misses where the defender made no deliberate escape (no dodge, no LT press, not flying flat out, not on a flee run), under 10%. On this batch that's 17 of 307, about 5.5%.
- **No change to `trackMax` (1.5) or `missSlackBh` (0.5):**
  - 6 of the remaining 17 moved after reading the snap's crouch. That's the defender's skill, and catching them would take it away.
  - The rest is under 4%. The edge snap stays a gamble.
  - Misses after a read are reported on their own line.
- **The computer doesn't snap at a rival flying flat out** (faster than 1.5 times plain flight speed, G). It uses LT or the long strike instead. A computer whiffing snaps at a fleeing rival looks broken, and those are the presses a player would never make. Encounter's, in the computer's data, every level.
- **Who builds:** Encounter (the snap's row definition and the computer's choice), paper until the well lands.

### An "escape" miss carries the attacker on (2026-12-03, s473's look gate)

**OK, with one change: the carry is momentum, not a lock.** On an "escape" miss only (rival fleeing flat out), the attacker keeps the snap's speed after him for a short beat, about pursuit's slip-away length, with no exchange and no second catch. **His stick and LT stay live from the first tick:** any input takes over at once (LT flies on flat out, stick away or neutral brakes), and with no input it carries the beat and eases off. "Drift" and "commit" misses keep the brake.
