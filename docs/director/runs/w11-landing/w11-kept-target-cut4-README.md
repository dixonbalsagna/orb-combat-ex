# w11-kept-target, fourth cut: the kept target in Pile-On (the target spec's step 1)

Encounter, 2026-12-09. **The fourth cut is small and gates switching the kept target on.** It goes on top of the second and third cuts (`docs/director/pending/w11-kept-target/` and `w11-kept-target-cut3/`, landing with the switch off), on main 260db9503 with both applied. It carries one finding from the EP's reading of the third cut (Game Design's ruling, 2026-12-09: "The near tie keeps your target only while your target is within the press's reach"), a staged sweep, a tighter seeded-run check, and edge (c), which one condition closes. This README replaces the earlier cuts' as the description of the whole step. **Behind one switch, off on main:** `data/director/interrupts.json` `target.enabled` false.

**The fourth cut, in short.**
- **Finding 3 (confirmed by a row on the third cut, then fixed).** The target's near tie had no reach check. With the target 20 bh off on the stick's line and a body 5 bh on the same line, the stick right and X swung at the air: the far target was "kept" by the tie, then was out of reach. Now the near tie keeps the target only while the target is within the press's reach.
- **A staged sweep** (insurance): the target past reach, the stick in each of the 8 directions, a body 1.5 or 5 bh off inside the stick's cone or out of it. All 32 cases come out as the rule says. On the third cut it caught finding 3 too, at the stick straight ahead (30 of 32).
- **T14's `fall` check is tighter:** a fall cue explained only by a kept press's fallen blow body must give a new target within `stringStepBh` (1.5 bh), or nobody.
- **Edge (c), closed by one condition (confirmed by a row on the third cut).** A shot mid-blow points the target at C, the partner fells C, the fall's rule hands the next body D, and the blow's own body B stands: the third cut threw the kept press at D. Now, while B stands, the kept press goes to the target only if it is B or one this player's own press chose during the blow; otherwise it is dropped, said. (It could instead go back to B, the body the string was on; the drop was chosen because the player's last choice was C, and B is no longer their target.)

**What it does with the switch on:** in Pile-On each player keeps one target, or nobody, until they point at someone else, the target falls, they fly past the leash, or they escape, or a press takes the enemy on them while the target is out of reach. It removes surprise cases S1 to S8 and S13 of the spec (`docs/ep/proposals/target-and-partner-spec.md` section 3), by section 4's order.

**What it was reviewed against:** the spec's sections 3, 4 and 9, Game Design's rulings of 2026-12-07 ("Target and partner"), and Game Design's rulings for the second and third cuts (2026-12-09: the enemy on you, the flick picked as it is made, the surprise row's wording, the nearest within `tieBh` of the best line, and a dropped kept press said quietly). **Not in this park:** Game Design's other rulings of 9 December belong to step 5: the turn along the stick's cone out to the leash when a press finds nobody, the hold's take, and the leash dropping a target only while the gap grows. The spec's section 12 "kept before near as one data switch" is left out.

## The parts

| File | Owner | What |
| :--- | :--- | :--- |
| `w11-kept-target-cut4.patch` (sha1 985bb957) | Encounter | on top of the third cut: `sim/director/horde.gd` +7 / −5, `sim/director/tools/horde_check.gd` +106 / −2. The data and the schema are the second cut's, unchanged |
| (the third cut) `docs/director/pending/w11-kept-target-cut3/w11-kept-target-cut3.patch` (a4f1ef4b) | Encounter | landing after the second |
| (the second cut) `docs/director/pending/w11-kept-target/w11-kept-target.patch` (f4e0af8e) and `grant-tools-schema.patch` (30c28cc2) | Encounter; Tools | landing first, with the switch off |

Apply the second cut's two, the third, then this one, each with `git -c core.autocrlf=false apply`. All four applied unchanged on 260db9503.

## The rule as built (section 4, in order)

At a press (X, Y or B, a right-stick strike, a shot):
1. **Pointed.** A stick pushed past `stickPast` (0.5) points inside `coneDeg` (45°) either side, within the press's reach, any direction. Among the bodies within `tieBh` (1 bh) of the best line (the line distance of the body nearest the line), it takes the nearest to the fighter: a farther body beats a nearer one only if it is more on the line by more than `tieBh` (Game Design, 2026-12-09). X, Y, B and shots read the left stick; a right-stick strike reads the right stick's direction. **While trading** (the target within `tradeBh`, 2 bh) the left stick never re-picks; the right stick still does (Pile-On's first size: the flick means "that one"). **A near tie keeps the target,** checked first: a target **within the press's reach**, in the cone, within `tieBh` of the best line, is kept (finding 3).
2. **Kept.** Otherwise the target, if it is in the fight and in reach. **Past the reach, an enemy within `tradeBh` (2 bh) comes first:** the nearest, the one in front first, any side. It is hit and becomes the target (said `press`); Game Design, 2026-12-09. With nobody that close, a tap swings at the air and the target is kept (step 5's hold will fly to it).
3. **Near.** With no target: the nearest body within `nearBh` (8 bh), the one in front first.
4. **In front.** Otherwise the nearest body in front within reach.
5. **Nobody.** A swing at the air, said, and the fighter turns to the nearest body anywhere. A shot with nobody is refused, said (`press_refused horde_none`), and nothing is fired.

The target changes only: by pointing (1); by a press that takes a target (from nobody, steps 3 and 4; or the enemy on you, step 2); when it falls (the nearest body in front within `nearBh`, else nobody; never someone across the field); past `leashBh` (30 bh) from it (nobody); on escape (nobody). A dodge keeps it. Being hit never changes it.

**A kept press** (pressed while a blow is on its way):
- **A right-stick flick picks its body as it is made,** by step 1 (cone, reach, near tie); Game Design, 2026-12-09. If that is a body other than the target, the kept blow goes to it when thrown, as long as it stands and is in reach, whether or not the last blow's body fell. It becomes the target then (said `point`): the change is made as the strike starts, never during one (Controls).
- **Otherwise, and for a kept X, Y or B:** while the body its blow was at stands, it goes to the target if the target is that body or one this player's own press chose during the blow; a target the fall's rule handed over meanwhile doesn't take it, and the press is dropped, said (edge (c)). Once that body has fallen: to a live target this player's own press chose during the blow (a shot's point); otherwise it steps to the nearest body within `stringStepBh` (1.5 bh), which becomes the target, or it is dropped, said (`horde_blow air`, source `kept`; Game Design: said quietly, with no whiff). **A target the fall's rule handed over (a partner felled the body first) never takes it** (finding 1). It never takes a new body further off (S8; Game Design's Pile-On page section 6). A kept face press doesn't re-pick by pointing.

**A blow keeps the body it started with** (Controls): its landing reads the body it was thrown at, not the mark at the landing.

**Shots** are chosen at their own press by the same order, with the leash as their reach. The bolt is fired at the target as before (`SimRoster.opp`, the mark).

## State and the hash

- The target is the seat's mark (`S.horde.mark`, hashed today). Four director integers say the rest: `T_ON` (1 while the mark is a target, 0 for nobody), `T_BLOW` (the body the blow in hand was thrown at), `T_FLICK` (the body a kept flick picked as it was made) and `T_MID` (1 while the target is one this player's own press chose during the blow in hand). They are a block of `f.act.dirI` (hashed) after the shot dodge's, the last block of the chain (`DirBands._sb() + SN_N`). No grant from Simulation is needed: nothing in `sim/core` changes.
- A seat's integers are sized to that block only once the switch is on in a horde match. T15 proves the switch off never sizes them, and that a long one-on-one never reaches the block.
- With nobody, the mark only says whom the fighter faces (`SimRoster.opp`, the facing line). When that body goes it moves to the nearest body on the side the fighter faces. If there is none, it stays, so the fighter never turns by itself; the turn is step 5's, on a swing at the air.
- **Golden-neutral:** Pile-On isn't in the golden's matches, and the switch is off.

## The cue

Every change of target is said once, on its tick, as an fx event (a view field, outside the hash): `cue horde_target`, text the cause (`point`, `press`, `fall`, `leash`, `escape`), **source `keys|had|own`**:
- `keys`: the new target's keys (empty for nobody);
- `had`: 1 when the player had a target before the change. A `point` or `press` from nobody is quiet; from one enemy to another it is heard;
- `own`: 1 for a `fall` this player's own blow or shot made, so the knock-out carries it.

These two facts are for sound and rumble (the stand-in's `docs/ep/proposals/target-feel-spec.md` section 3; the EP asked for them in this cut). For example, `p4|1|0`, or `|1|1` for a target this player felled with nobody left near. Also new with the switch on: `horde_blow air` with source `kept` (a kept press dropped), and `press_refused horde_none`. Audio's and UI's horde tables don't know these yet; with the switch off they are never sent (see below; the EP has logged both).

## Data (`interrupts.json` `target`; Game Design's first values)

| Key | Value | Spec |
| :--- | ---: | :--- |
| `enabled` | false | the switch |
| `stickPast` | 0.5 | "pushed past half" |
| `coneDeg` | 45 | the cone |
| `tradeBh` | 2 | trading distance; also how near the enemy on you must be with the target past reach |
| `tieBh` | 1 | the near tie |
| `nearBh` | 8 | near |
| `stringStepBh` | 1.5 | the kept press's step |
| `leashBh` | 30 | the leash; also a shot's reach |

The hold time (10 ticks) is step 5's and isn't added here.

## The rows (`horde_check` T13 to T15; 179 checks, 0 failed)

**T13: each surprise case on a staged scene, the switch on against off.** Off is the control: it shows today's surprise, so each row can fail. In the row text, `pN` is the body's slot; a cue's source is its keys (slot + 1).

| Case | On (the fix) | Off (the control) |
| :--- | :--- | :--- |
| S1, the hop: a tough target 0.9 bh in front, a weak body 0.7 bh behind | X stays on the target | X hops to the weak one |
| S1: no target, no stick, one body 10 bh behind | a swing at the air | a lunge at it |
| S2: trading (target 1.2 bh left), backing off with the stick right, a body 12 bh right | stays on the target | flies 12 bh right |
| S2: past trading (4 bh), the stick at a body on its line | picks it (a rule row) | picks it |
| S2: the body right but 53° up (outside the cone) | the target is kept | picks it (by side) |
| S3: the stick up, a body 6 bh above, a nearer one 3 bh to the side | the one above | the nearer one |
| S4: a right-stick flick left, the left stick leaning right | the body on the left | the body on the right |
| S4: trading, a right-stick flick at a body on the other side | picks it | (the left stick's side) |
| S5: target 4 bh behind, the stick at a body 6 bh in front, RB with X | the bolt at the one in front | at the punched one |
| S5: the same with no stick | at the target, kept | — |
| S6: the target falls; a body 5 bh in front, a nearer one 2 bh behind | the one in front, said once (`fall`) | the nearest, behind, unsaid |
| S6: nobody in front within 8 bh | nobody, said | the nearest |
| S7: the target faced 1.5 bh in front, a nearer body behind | the press goes at the one faced | at the one behind |
| S8: X twice at a fodder target, a body 10 bh off; the first blow fells it | the kept press dropped, said, no lunge (moved 0.0 bh) | lunges 9.2 bh at the far body |
| S8: a body 1.2 bh behind instead | the kept press steps to it | — |
| S13: between waves, RB with X | refused, said (`horde_none`), nothing fired | a bolt at a body not in the fight |
| Flick (1), Game Design's row: trading a tough A 0.8 bh in front, a flick at B 4 bh behind mid-blow, A stands | the next blow goes to B, said `point` | to the nearest, A |
| Flick (2): the same, the blow fells A | the next blow still goes to B, said `point` | — |
| Flick (3): a flick at A itself, the blow fells A, a body 10 bh beyond A on the line, nobody within 1.5 bh | dropped, said (`kept`), moved 0.0 bh | lunges 10.0 bh at the far body |
| Flick (4): X kept instead of a flick | the target, kept | — |
| The enemy on you, Game Design's row: the target 20 bh off, a body 1.5 bh behind, X with no stick | hits that body, said `press` | — |
| ... its control: the body at 2.5 bh | a swing at the air, the target kept | — |
| The cue's `had`: the stick up at a body with no target; the stick at another body with a target 4 bh off | `point p3\|0\|0`; `point p4\|1\|0` | — |
| The cue's `own`: X fells a fodder target; a kept press steps 1.2 bh on and fells that one too; a fall someone else made | `fall \|1\|1`; `fall p4\|1\|1` then `fall \|1\|1`; `fall p4\|1\|0` | — |
| **Finding 1:** two players; seat 0 throws X at B 3 bh in front with X kept, seat 1 fells B first, the fall hands seat 0 a body 5 bh in front, nobody within 1.5 bh | the kept press dropped, said; seat 0 moves 0.00 bh after its blow whiffs | lunges 4.2 bh at the handed body. The second cut did the same: this row failed on it |
| Finding 1's other side: a shot mid-blow points the target at a body 5 bh behind; the blow fells its own | the kept press goes to the one the shot chose | — |
| **Finding 2 (1):** no target; 1 bh away 0.4 off the line, against 12 bh away 0.2 off | the near one | control, `tieBh` 0 (the old pick): the far one, an 11.2 bh lunge |
| Finding 2 (2): 3 bh away 1.5 off, against 10 bh away 0.2 off | the far one (pointing still reaches past) | — |
| Finding 2 (3): the target 5 bh away 0.3 off, a body 1 bh away 0.6 off | the target kept | control, no target: the 1 bh body |
| **Finding 3 (1), Game Design's row:** the target 20 bh right on the stick's line, a body 5 bh right on the line, the stick right, X | the 5 bh body, said `point` | the third cut swung at the air (its run is in the records) |
| Finding 3 (2), Game Design's control: the same scene with no stick | a swing at the air, the target kept | — |
| Finding 3 (3): the target 10 bh off on the line instead, in reach | the near tie keeps it; the press goes at it | — |
| **The sweep:** the target past reach (20 bh, 2° above the line ahead); the stick in each of the 8 directions; a body 1.5 or 5 bh off, 15° off the stick's line (in the cone) or 90° off (out) | all 32 as the rule says: in the cone, pointed (16); out of it within 2 bh, the enemy on you (8); out of it at 5 bh, a swing at the air with the target kept (8) | the third cut: 30 of 32 (the stick straight ahead: the enemy on you, and the air, where pointing was due) |
| **Edge (c):** seat 0 on B 3 bh in front, X thrown with X kept; a shot mid-blow points at C 5 bh behind; C falls to someone else; D, 6.5 bh behind, is handed over; B stands | the kept press dropped, said | the third cut lunged at D (its run is in the records) |
| Edge (c)'s control: the same scene with the shot pointed at D itself | the kept press goes to D (the player chose it) | — |

The rule's other rows (on): a near tie keeps the target (0.3 bh nearer the line), 1.5 bh nearer picks it (said `point`); no target: the nearest within 8 bh in front first, else behind within 8; past the leash (31 bh) nobody, said; escape lets go, said, a dodge keeps it; a pack blow landing on the player leaves the target.

**T14: seeded runs.** Four runs of 5,000 ticks: alone from wave 1, alone from wave 5, two players from wave 5, and alone from wave 8. The pad leans the left stick every way in turn, mashes X with the stick at rest, and presses Y, RB with X, right-stick flicks, dodges and escape. Every horde_target cue is checked against the tick, cue by cue: `point` needs a press with a stick or a kept flick's own body; `press` needs a press, taking a target from nobody or the enemy on you with the target past reach; `fall` needs the target out of the fight, or the kept press's blow body out of it (its 1.5 bh step, from nobody or from a target the fall's rule handed over; counted as a kept press); `leash` 30 bh; `escape` its press. The cues must end where the target stands, and a change with no cue counts as silent.
- **On: 0 changes from any other cause, 0 silent.** 147 by pointing, 651 by a fall, 23 by escape, 0 by the leash; a press took a target from nobody 236 times and the enemy on you 0 times; a kept press's own step (from nobody or from a handed-over target) twice, each within 1.5 bh or to nobody.
- **0 fresh presses swung at the air with a body within 2 bh.** That count has no control, and the pad's play never put a far target and a near body together (0 such presses, here and in the mash read). The staged row and its control above are what prove the enemy-on-you rule.
- **Off, the control: 82 changes with nothing to explain them** (the first: tick 216, X with the stick at rest, from slot 4 to slot 2).
- **A bug the second cut's runs found and fixed:** a shot pressed while a blow was on its way changed the target, and when the blow's own body then fell the kept press stepped 1.5 bh to a third body while the new target stood. The step waits for the target itself to fall. Finding 1 narrows that exception to a target the player's own press chose during the blow.

**T14's `fall` check (fourth cut):** a fall cue explained only by a kept press's fallen blow body (from nobody, or from a target the fall's rule handed over) must give a new target within `stringStepBh` of the player, or nobody. It held across the four runs.

**T15: the state.** The switch off never sizes a seat's integers to the target's block (most 674, the block at 704). A 100 s one-on-one in the build Orb plays never reaches it (most 680). On, a press sizes it to 708.

## The gate (main 260db9503 plus the second cut's two patches, the third cut's and this one; headless through `tools/godot-run.sh`, a fresh data folder a run, below normal, at most 3 at once)

| Run | Result |
| :--- | :--- |
| `horde_check` | 179 checks, 0 failed (main 127); 461 s beside the two other lanes, against about 183 s for main's 127 |
| Golden, regenerated | byte-equal to main's, ad8cf006 |
| Parity | 89 rows, 0 FAIL, exit 0 |
| `validate.js` | 351 files, 0 errors, the 2 warnings main has |
| Determinism lint and self-test; two-fighter ratchet | ok; 331 against 365, the same as main 260db9503 |
| The other 21 director CI lines | all pass (sigafter `--ci`, carryon, blur_loop, chase_tap, press_decides, match_end, stray_beam, aim_throw, launch_cone, flee_brink, swing_landmark, neutral_aim, shot_dodge, snap_rules, horde_lone, beam_trial `--ci`, grab_charge `--ci`, floorlift, plane, hold_answer, bark_reads); no SCRIPT ERROR in any log |
| **The switch off leaves Pile-On as it was** (an A/B probe on main 260db9503 and on the park: alone and with two, from waves 1, 5 and 7, a pad pressing everything, 6,000 ticks each) | all 80 gameplay hashes identical |
| The schema, broken on purpose (the data and schema are the second cut's, unchanged) | `coneDeg` 120: 1 error; an unknown key: 1 error; the data without the grant: 1 error (`/target [additionalProperties]`) |
| Apply check | the second cut's two patches, the third's and this one apply in order to a fresh 260db9503 and give the gated files byte for byte; 0 CRLF |
| The new rows against the third cut | finding 3's row fails there (a swing at the air), the sweep fails 2 of 32 (the stick straight ahead), and edge (c)'s row fails (the kept press lunged at D); all pass here |

Records: `docs/director/runs/260db9503/w11-kept-target-cut4/`. The third cut's are in `docs/director/runs/260db9503/w11-kept-target-cut3/`, the second's in `docs/director/runs/6a79e695e/w11-kept-target/`, the first's in `docs/director/runs/b2f45a591/w11-kept-target/`.

## The mash re-read (the spec section 8; reported, not gated; `horde_check -- mash`)

A pad that only mashes X (8 a second, flying at the nearest body with the stick toward it). Alone, seeds 5 and 6, 4 minutes each, on 260db9503 with the second, third and fourth cuts (the same numbers as the third cut's):

| From | Switch | Felled | Body lost a run | Swings at the air (kept presses dropped; with a body at arm's length; of those, fresh presses) | Blows |
| :--- | :--- | ---: | ---: | :--- | ---: |
| wave 1 | off | 1,242 | 4% | 1,253 (0; 0; 0) | 2,224 |
| wave 1 | on | 1,174 | 8% | 1,977 (748; 63; 0) | 2,109 |
| wave 5 | off | 726 | 4% | 542 (0; 0; 0) | 1,504 |
| wave 5 | on | 726 | 6% | 932 (399; 30; 0) | 1,523 |

Mashing is a little weaker at clearing the weak ones (5% fewer felled from wave 1) and takes about twice the body lost (the second cut's read: 6% and the same doubling). It is no stronger against the tough ones (the same felled from wave 5). The extra swings at the air are almost all kept presses dropped after a fall (S8's fix): a mashed press no longer lunges on to the next body. Every swing at the air with a body at arm's length is such a dropped kept press, none a fresh press. Both runs cleared every wave in 4 minutes either way, a QA matter.

## Readings (the stand-in's verdicts)

1. **"It never lunges"** (the kept press) is read as "it never takes a new body further off than 1.5 bh"; at its own standing target it is thrown as any blow is. **Yes.**
2. **"With no target and no stick"** (step 3) is read as "no target, and the stick picked nobody". **Yes.**
3. **Taking a target at a press** is said `press` and is its own cause. **Yes;** Game Design has put it in the surprise row's causes (2026-12-09), and T14 counts it in two parts.
4. **A shot's reach** is the leash (30 bh). **Yes.**
5. **A kept face press doesn't re-pick by pointing.** **Yes.** A kept right-stick flick does, as Game Design ruled (above).
6. **Nobody faces as before, without turning by itself.** **Yes.**

## A note for step 5 (Game Design: the held flight belongs to step 5, so a note rather than a row)

With the target past reach, a held press flies to it only where a tap would swing at the air: no stick (or an empty cone), and nobody within `tradeBh`. In finding 3's scene the stick picks the 5 bh body, so a hold there is the ordinary held press at that body, and with someone on you the enemy on you comes first (Game Design's ruling (a) of the second cut). Step 5's rows should include finding 3's scene held for 10 ticks: with the stick right, no flight; with no stick, the flight to the far target.

## Before the switch goes on (others' parts, not in this park)

- **Audio:** Audio's `w11-target-cues` (parked: `horde.target` reading `keys|had|own`, and `air` from `kept` quiet) lands with the third cut, per the EP.
- **UI:** done on main (e4e33fd86, Legal RL-383): "No target" for `press_refused` `horde_none`, and the "New target" caption for the change knock.
- **Step 2** (Animation, Combat, Controls): the head and chest turn and the squaring-up pose read the target (`S.horde.mark` while `DirHorde.hasTarget`), and the rumble tick goes on `horde_target`.
- **For Orb's play to watch:** S5 is fixed past 2 bh only. While trading, a shot follows the target until the D-pad (Game Design's ruling as written).

## Known edges, unchanged from main

- A bolt already queued when its target falls to nobody fires at the body the fighter faces. With nobody on that side, that is the fallen body, parked out of the fight: the same as main does between waves today. Dropping queued bolts when the target goes to nobody would be a few lines in a later step.

## Size and CI time

With the second and third cuts, against main: `horde.gd` +318 / −8 (my sheet guessed 40 to 80; the full five-step order, the cone and its band, the reach on the near tie, the enemy on you, the string step, the flick picked as made, the blow's own body, the press chosen mid-blow, the cue's two facts and the state block are what it took); `horde_check.gd` +1,040; `interrupts.json` +11; the schema +17. The fourth cut alone: `horde.gd` +7 / −5, `horde_check.gd` +106 / −2. **CI time:** `horde_check` grows from about 183 s to 461 s here, measured beside the two other gate lanes (the third cut's 402 s and the second's 344 s were too) (T14's seeded runs are most of it; the mash read only runs with `-- mash`).
