# w12-hold-to-go: hold to go in Pile-On (the target spec's step 5)

Encounter, 2026-12-09. **Hold to go, behind its own switch, off on main:** `data/director/interrupts.json` `target.hold.enabled` false. It needs the kept target on as well (`target.enabled`, landed on main 8c330dffc, off). Built on main b16fc0a3e.

**Reviewed against:**
- the spec's section 4 (the six conditions, the rows, the change causes) and section 9 row 5;
- Game Design's rulings of 2026-12-07 (1, hold to chase in Pile-On) and 2026-12-09 (2, the hold with no target; 3, a held press's cone; and the ruling on a hit mid-flight);
- the Pile-On page's section 6 sentence marked for step 5;
- the EP's amendment from the stand-in (2026-12-09: mash, a gentle start, one hold one blow, a hit, the causes, the enemy on you, off byte-identical) and the row for 0 second blows.

## What it does with both switches on

A face press (X, Y or B) in Pile-On that finds nobody to hit swings at the air, as before. Held, it flies the player after their own target:
- **Only when your target is past the lunge's reach at the press.** Inside reach, a held press is unchanged.
- **After a hold of `hold.ticks` (10).** The count starts at the latest press, and until then it is the tap's swing at the air. Every new press is a new choice and restarts it, so **a mash never flies**.
- **It starts gently:** it eases in over `hold.easeTicks` (6) to `hold.speedMul` (1.0) of the player's flat-out flight, and never faster. Let go at 11 or 12 ticks, it has moved 9.7 or 29.2 units, under half a body height (37.5).
- **After your own target only:** the one you had at the press.
- **With no target, the hold takes one** (Game Design, 2026-12-09). The press swings and turns you to an enemy, by section 4's step 5. After its 10 ticks, the hold takes that enemy as your target, said (cue `horde_target`, text `hold`, source `keys|0|0`), and flies. If that body has gone, it takes the nearest, as the turn would. A target the leash lets go during the count leaves a hold with nobody, which takes whom you face, so no hold goes nowhere. A tap never takes a target.
- **Only with nobody within `tradeBh` (2 bh).** An enemy on you at the hold's tick takes the hold's one blow instead: it becomes your target (`press`), and nothing flies.
- **In reach, the lunge of the held button takes over,** wind-up and all, on the tick the flight comes within reach. One hold is one flight and one blow:
  - Still holding after that blow lands throws nothing more.
  - On a Simple layout, where a held X becomes the layout's Heavy (the medium) at 12 ticks and the heavy at 28, the arrival throws the weight held then. Its later hold edges throw nothing.
  - A fresh press is a new choice and throws.
- **What stops it, at no cost, on its own tick:**
  - letting go, a dodge or a guard;
  - **a hit landing on you** (`hold.onHit` "ends", Game Design's ruling, 2026-12-09). It doesn't fly again while you keep holding: you let go and press again. Being hit never changes the target. `"fliesOn"` would fly on, with no code change;
  - **your target falling:** you stop where you are, and the flight never moves to the fall rule's new target. A fall your partner causes gives the same knock and tap as any fall you didn't cause (`horde_target` `fall`, own 0);
  - any other change of target, a blow of your own, or a new press.
- **Ended with the button still held, the hold is spent until you let go:** nothing more comes of it, and a Simple layout's hold edge is swallowed.
- **Every start and stop of a flight is said with its cause:** cue `horde_hold`, text `go` or `stop`, source the cause, for Camera, Audio, Animation and Controls.
  - Starts: `target` (your kept target) or `take` (the one you turned to face).
  - Stops: `letgo`, `dodge`, `guard`, `arrived`, `hit`, `fell`, `target` (point, leash or escape), `blow`, `press`, `notfree`, `taken`, `down`, `left`.
  - The same is told in the debug feed (below).

Two more of Game Design's 9 December rulings come with the same switch:
- **The far cone.** A press that finds nobody to hit, with the stick past `stickPast`, turns you to the body the stick points at inside the 45° cone, out to `leashBh` (30 bh). Without the stick, the turn goes to the nearest body anywhere, as before. A press that hits someone in reach is unchanged.
- **The leash drops a target only while the gap grows.** A target taken past 30 bh is kept while the gap closes or holds.

## The parts

| File | Owner | What |
| :--- | :--- | :--- |
| `w12-hold-to-go.patch` (sha1 c78c470e) | Encounter | `sim/director/horde.gd` +196 / −5, `sim/director/tools/horde_check.gd` +743 / −5, `data/director/interrupts.json` +1 (the `target.hold` block) |
| `grant-tools-schema.patch` (sha1 979ed638) | Tools (the brief's grant: "its schema line") | `tools/schemas/director-interrupts.schema.json` +16 / −2: `target.hold`, closed, its five keys required, `speedMul` at most 1, `onHit` one of `ends` and `fliesOn` |

Apply both with `git -c core.autocrlf=false apply`. Both applied unchanged on b16fc0a3e. They must land together: `validate` fails on the data without the schema line.

## How it is built, and why

- **The switch** is `target.hold`, beside the kept target's numbers, which the hold reads (`leashBh`, `stickPast`, `tradeBh`). It is not in `data/fight/horde.json`, because that file's text is hashed into every Pile-On replay's header (`SimReplay`, `SimHorde.dataHash()`). A new key there would change every saved Pile-On replay's data hash, even with the hold off. `interrupts.json` isn't hashed.
- **The flight is stepped in the director, one step a tick.** The core steps the fighters before the director (`SimCore._fightTick`: `stepFighter`, then `dirUpdate`). A rush made for the next tick would still move the player on the tick they let go. So `_holdFly` moves the fighter itself: straight at the target, held by the ground and the ceiling. It then parks the fighter with a still rush (a point rush where they stand), so the next tick's own flight doesn't add to it. Letting go clears the park on the same tick, and that tick moves the player by nothing.
- **The first tick of a flight** comes after the player's own flight for that tick, because the fighter is parked only from then on. From the second tick on, each tick is exactly one step.
- **Speed and the hit test:**
  - The speed is `SimShots.flatOut`: the fighter's own flat out at their power, the number the lunge reads.
  - A hit is told by `breathT`, which the core sets for every blow or shot that lands or is blocked. The hold keeps it from the press (`T_HB`, in 600ths of a second), so any hit since then changes it.
- **Face buttons only.** A right-stick strike's hold is its charge ladder, and a shot is a blast; neither starts a hold, and either ends one as a new press. "The attack held" is any of X, Y or B down, because a Simple layout's one button goes from light to medium to heavy as it is held.
- **The far cone** uses step 1's pointing rule (among the bodies within `tieBh` of the best line, the nearest to the fighter), out to the leash. It applies only at step 5, with no target. With a far target kept, a press keeps it and the hold flies to it; changing to another far enemy is the D-pad's job (step 4).
- **The leash with the hold on** drops a target past `leashBh` only on a tick the gap is larger, in whole units, than on the tick before. With the hold off it is as landed.
- **State.** Five more of the director's hashed integers per seat, after the kept target's four: `T_HOLD` (the press tick), `T_HT` (the body it goes after), `T_GO` (counting, flying, spent), `T_GAP` (the leash's last gap) and `T_HB` (the hit mark). They are sized only with the hold on (`T_HN` 9 against `T_N` 4), so a kept-target match with the hold off hashes as on main (the A/B below).
- **The debug feed:**
  - A flight's start: `<fighter> HOLDS TO GO`, with the cause (`target` or `take`), whom it flies after, the distance, the lunge's reach, the ticks held and the ease.
  - Its end, and an arrival or an enemy on them with no flight: `<fighter> HOLD ENDS`, with the cause, why, and the ticks after it could fly. For example: "arrived: REFERENCE (p3) in reach (17.6 bh): the lunge of the held button takes over, wind-up and all; one hold, one blow". Others: "letgo: let go", "dodge: a dodge", "fell: REFERENCE (p3) fell: he stops where he is, and the flight never moves to someone else".
  - A tap or a short hold writes nothing.
- `holdBlind` is a tests-only static (letting go doesn't end the flight), for T16's negative controls, as `SimFighter.loopBlind` is for the loop check.

## The rows (horde_check T16; the hold on unless marked; every one against a control)

Staged scenes (one seat, still bodies):
- **wait:** the target 25 bh off, X held. The press swings at the air on its tick and nothing moves for 10 ticks. Then the flight goes straight at the target: it eases in over 6 ticks, then each step is that tick's flat out. In reach, the lunge starts on that tick. The cue says `go target`, then `stop arrived`, and the feed tells both. Control: the hold off never flies.
- **stop:** letting go, a dodge and a guard each end the flight on their own tick, with no step of it that tick, said `stop` with the cause. Control: with the release blind, it flies on.
- **own:** the target 25 bh right and a nearer body 20 bh behind: every step goes right. Control: the hold off.
- **take:** with nobody, the press turns him to the nearest. There is no target for 10 ticks, then that body is taken, said `hold` (`keys|0|0`) and `go take`, and flown at. Controls: a tap, a hold of 10 ticks let go, and the hold off.
- **cone:** with nobody and the stick at a body 26 bh in front, the turn goes to it and the hold flies to it. Controls: the hold off, and a body past the leash.
- **reach:** a body 12 bh behind (in reach, but behind and past 8 bh): the hold takes it and the lunge starts at once, with no flight.
- **fall:** the target falls mid-flight. He stops where he is, still holding, said `stop fell`, and never flies or lunges at the new target.
- **pressed:** a press that hits someone (the enemy on you; the target in reach), and a right-stick strike, each held 30 ticks, never count a hold.
- **leash:** a target 35 bh off is kept while the gap holds and dropped once he opens it. A take past the leash is kept while the flight closes the gap. Control: the hold off drops it at once.
- **ease:** X let go at 11 and 12 ticks has moved 9.7 and 29.2 units, under half a body height. Control: `easeTicks` 1 moves 116.7.
- **hit** (Game Design's row 1):
  - Flying at a target 20 bh off, a body beside him lands its blow with the button held: said `stop hit`, no flight after it, and the target kept.
  - He lets go a tick and presses X with the hitter 1.5 bh away: the hitter is hit, cause `press`.
  - Control: `onHit` "fliesOn" flies on.
- **on you:** a body brought to 1.5 bh during the count. At the hold's tick there is no flight; the hold's one blow takes it, said `press`. Control: left far, it flies.
- **once** (0 second blows):
  - X held 70 ticks gives one blow, and nothing after it lands.
  - A Simple layout's held button: the arrival throws the weight then held (the medium), and the edge at 28 throws nothing.
  - Control: a fresh Y after the arrival throws a second.
- **partner:** the target falls to the partner mid-flight: said `fall` with own 0, the same as a fall the check makes, and `stop fell`.

QA's mashers (`qa/godot/players.gd`'s masher shape: a press of a button every gap ticks, held tap ticks), in Pile-On alone from wave 5, 2,000 ticks each. **Flights started: 0** (expected 0), in 1,457 presses:

| Masher | Presses | Flights started |
| :--- | ---: | ---: |
| X every 8 ticks, a one-tick press (QA's default) | 250 | 0 |
| X every 8, held 7 | 250 | 0 |
| Y every 6, held 5 | 334 | 0 |
| B every 9, held 8 | 223 | 0 |
| X and Y in turn every 5, each held 9 (a button always down) | 400 | 0 |

Control: T16's holder on the same run starts 2 flights in 53 presses.

Seeded runs with `_holder`:
- The pad: the roamer's play, then flying away until nobody is in reach, then X held 6 to 42 ticks, the stick at rest, toward or away, sometimes a dodge or a guard.
- Two runs of 4,000 ticks from wave 5, alone and with two.
- The rows:
  - 0 chase ticks without the attack held (control: the release blind counts some);
  - every chase tick after the flier's own target, toward it, never faster than flat out;
  - 0 holds that go nowhere;
  - 0 unexplained target changes, the hold's take, the enemy on you at the hold's tick and the growing leash among the causes;
  - every flight starts with nobody within 2 bh;
  - 0 flight ticks after a hit landed in a hold until let go or pressed again (Game Design's row 2);
  - one hold, one blow: 0 blows after an arrival's while still held.

State: a press sizes a seat's block to 4 with the hold off and 9 with it on.

## The gate (on b16fc0a3e with both patches; through the launcher, headless, below normal priority, a fresh data folder each run)

| Run | Result |
| :--- | :--- |
| horde_check | 220 checks, 0 failed, in 507 s with two other lanes running (the landed cut 4's 179 took 461 s the same way; T16's 41 rows take about 100 s alone). Its T1 to T15 lines are word for word those of the cut 4 record |
| The golden, regenerated | byte-equal to main's (ad8cf006) |
| Parity | 89 rows, 0 failed |
| validate | 351 files, 0 errors (the 2 warnings are main's: two audio files with no schema). The schema line refuses a bent hold block: `speedMul` 1.5, `easeTicks` −1, `onHit` "sometimes" and an extra key give 4 errors |
| The determinism lint, and its self-test | ok |
| The two-fighter ratchet | 331, as on main |
| The other director checks (the 22 CI runs) | all pass |
| Camera's `target_frame_check` | 22 checks pass |
| The A/B probe (Pile-On, four seeded runs of 6,000 ticks, a pad with both sticks, every press held a while, shots and escapes; the hash every 300 ticks) | the hold off: all 80 hashes equal main's, with the kept target off and with it on |
| The same probe with both switches on, run twice | the same 80 hashes both times, and different from the hold off (deterministic, and live) |
| Content screen; path leaks | clean; none |

All runs were finished by 23:06 Pacific.

Records: `docs/director/runs/b16fc0a3e/w12-hold-to-go/`.

## What it needs from others

- **Tools:** the schema line (`grant-tools-schema.patch`), granted in the brief, landing with the data.
- **Audio:**
  - a rule for the take's cue (`horde_target`, text `hold`) in `audio/data/horde_cues.json`. Game Design wants "the change's sound", and with no rule the cue is silent.
  - rules for the new `horde_hold` cue (`go` and `stop` by cause) if it should sound.
- **Camera, Animation, Controls:** `horde_hold` is theirs to read. It fires only with the hold on.
- **For switching it on:**
  - the look gate, because a flight is a new sight, and the park draws as a rush (the core's afterimage each tick of it);
  - and Orb's question 1, which decides whom it flies to.
