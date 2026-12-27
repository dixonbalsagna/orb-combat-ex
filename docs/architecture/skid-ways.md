# The skid's ways out: the core's side

Design: [the-skid.md](../design/the-skid.md). Controls' half: [lt-on-a-skid.md](../controls/lt-on-a-skid.md).
This page is what the sim does and what others read. It ships off.

## The switch and the data

- `data/fight/skid.json` (`tools/schemas/fight-skid.schema.json`). `"enabled": false`; a setup key `"skid"` sets it for one match.
  Read once a match into `S.skidOn`.
- `ways` is step 1: the three waits, the dig, the get-up, the fall, the kept presses, the hands-off grace. `takeOff` and
  `stamina` are step 2, each with its own switch (below). `tumble` is step 3, off and not built: its numbers are read into
  `SimSkid.tumbleTicks`, `tumbleHitTicks` (the shoulders, then the boots), `tumbleEveryTicks` and `tumbleMinSpeed`, for
  World, VFX, Audio and Animation.
- Off, there is no state (`f.skd` is null), no event, nothing hashed and nothing added to a replay's data hash. LT on the ground
  does nothing.
- On, `skid.json` and `brake.json` (the send's power and the dig's price are the brake's) are in the replay's data hash, and
  `f.skd`'s fields and the two input signals are in the gameplay hash. The state is a `SimState.SkidState`, so a snapshot takes it
  and a rewind puts it back. No draw from `S.rng`.

## Which skids

Any slide on the ground after a send. Not a signature's, finisher's or break's send (`launchSpecial`, the air brake's rule), and
not Pile-On's crowd. Pile-On's players are in.

## The two input signals

| Field of `SimIntent` | What it is | Bit of the packed intent | Who sets it |
| :--- | :--- | ---: | :--- |
| `brakeHeld` | The finger is on the brake control, whatever else is held. RT, LB, a transformation or a stagger never clear it | 53 | Controls; the computer |
| `brakeLetGo` | One tick: the player's own finger came off, on every release, thrown or not | 42 | Controls; the computer |

- The packed record is 54 bits. The intent version stays 5: every older packed intent reads as before. The replay already stores
  the record as two numbers, and the online input packet carries the whole integer.
- The host tells Controls `SimSkid.sendOf(fighter)` each tick: the send's number while the fighter is sent, else -1, for two things:
  switching a toggle off at the throw, and the stick's push in step 2.
- A let-go is `brakeLetGo` and nothing else: the held signal going away is never read as one, so another button, a stagger, a
  pause or a lost pad cannot fell anyone. It counts only while the dig is on, which is the skid's own state: outside a skid,
  and while ploughing, in a hop, going over or flat, the signal arrives and nothing reads it. A hold from before the throw
  counts like any other once the waits are over.
- A press is kept through a hit-stop by the input layer as any press is (`SimInputHub.consumed`), so `brakeLetGo` must be one of
  the edges it keeps: the sim reads it on one live tick.
- Until Controls sends the two, nothing digs.

## A skid, tick by tick

`SimSkid.tick` runs in `SimFighter.stepFighter`, after the air brake's tick. `SimSkid.show` runs at its end.

1. **Three waits, all of them:** the send's own (`ways.waits.window`: 8 to 20 ticks after the first touch, by the send's power),
   `ploughBh` body heights slid, and the thrower seen free to act since the send. LT held early bites on the first tick all
   three are true. `ways.waits.thrower` says what free is: `blow` (Game Design's), on their own, no exchange running and the
   pause after a launch over, so a blow of theirs could land; `free`, on their own again. The pause read is the whole one
   (`dirS.cool`), whoever threw: a person's press is let through sooner (`DirPress`), but the times of the page are the
   whole pause's. A thrower tied up elsewhere counts as free from `throwerMaxT` (40). The waits are counted in the skid's own
   ticks: the first touch is 0, and a tick frozen by a hit-stop doesn't count. A skid too short for this plays as with the switch off.
2. **The dig:** LT held on the ground. The ground's friction on the body is `dig.grip` times its own (half the extra with no
   energy) and the brake's `kiPerSec` comes off.
3. **The let-go**, against the speed on that tick (`f.slide`'s unit):
   - in a tumble at `getUp.alwaysBelow` or over: nothing (`let_go` `tumble`); the dig stops and it takes a new press;
   - under the line (`getUp.speed`; `hurtLegSpeed` with a battered or broken leg): **get up**, an even stop in `stopTicks`;
   - at the line or faster, once a skid: **the fall**, `fall.ticks` flat with LT ignored, the slide as it was;
   - the fall already used: nothing. (`fall.upToMul` can cap the fall: at that many times the line or faster a let-go is
     nothing, `let_go` `hand`. It ships at 0, no cap.)
4. **Dug all the way:** free on the tick they stop. A get-up that finishes: free. Otherwise the skid ends as today.

In a hop the dig comes off (`dig_off` `air`) and bites again on the next ground tick if LT is held. There LT is the air brake,
which only slows until the skid has opened (`SimSkid.holdsBrake`), and no further than where it would give control back, so
they fall on and land. After that the brake gives control back as it does today, with the grace (`SimSkid.braked`); no other way
back to control gets it. A new send ends the last one's skid and starts over.

## The ground (`sim/world/contact.gd`)

The body of a journey carries two fields, `grip` and `stopT`, filled from the fighter. So `WorldContact.journey()`, the predicted
path, counts a dig or a get-up while it is on.

- A get-up falls evenly to nothing, stays on the ground over anything under a body height (their own furrow's end among them; a
  higher wall or a longer drop still takes them, and a get-up that leaves the ground is over), and ends the journey as `up`.
- Wear: a get-up pays none for the last `leave.stop` of speed, as a slide that runs out never does. So on one unbroken slide a
  dig, a get-up and pressing nothing cost the same health within 1% (SK-7). On real ground they don't: a body that presses
  nothing is off the ground more, and speed lost in the air is not paid.
- A digging body does not start to roll. A dig on a body already rolling stands it out of the roll once it is under a roll's
  speed, and either way such a body takes the roll's braking (`tumbleBrake`) on top of the dig's.
- A get-up out of a roll turns it back into a slide. Both send `tumble_end` `recover`.
- A digging body takes the caps' tumble tail only past both time caps (a long slope could otherwise hold it for ever), and
  then it ends like any dig: free.
- A ground that hands control back while the body still skates (ICE SKID) waits while they dig or get up.
- `journey_end` kind is `stop` for both ways of ending free.

## The `skid` event

One type, `skid` ([fx-events.md](fx-events.md)).

| `text` | `kind` | Written |
| :--- | :--- | :--- |
| `open` | `up`, `takeoff`, `tired` | From this tick: a let-go would get them up; with the stick up would take off; or (`tired`) a way is near and they haven't the stamina even to get up. LT up, or held with the dig biting |
| `close` | `up`, `takeoff`, `tired` | No longer. Each kind takes turns on its own, any number of times a skid |
| `dig_on` | `held` | The dig starts to bite, and again after a hop or a fall |
| `dig_off` | `released`, `air`, `hit`, `end` | It stops biting |
| `let_go` | `takeoff`, `up`, `fall`, `hand`, `spent`, `forgiven`, `tumble` | The release is read; the last four do nothing. `hand` only with a cap set. `dur` with `takeoff`: ticks to the leave |
| `paid` | `takeoff`, `up`, `fall` | Stamina only: `amount` is what was paid |
| `take_off` | | They leave the ground; `dur` the climb's ticks |
| `get_up` | | With `let_go` `up`; `dur` ticks |
| `fall` | | With `let_go` `fall`; `dur` ticks |
| `stop` | `dug`, `up`, `takeoff` | The skid ends with them free. None when nothing was tried |

`open` is read after the fighter's step, so it says what a let-go on the next tick would do.

## Kept presses, and a held LT

- `SimSkid.keepLife(S, f, ticks)` is how long a press that could not be acted on may wait. It gives `ways.keep.digTicks` while
  the dig bites, more through the get-up, and the two together on the tick of control, so the presses of the last
  `keep.digTicks` of a dig and of the whole get-up are still waiting when the fighter has control. Elsewhere it gives `ticks`
  back. The director's action queue and stick buffer ask it (two lines of Encounter's).
- A press the director refuses at the time (the out-of-reach first-move rule) or spends at once (an energy press) is not kept.
- An LT still held from the skid does not dash until it is pressed again (the core clears `dash` while it is held on).

## What others call

On `SimSkid`: `sendOf(f)`, `upSpeed(f)` (the line), `skidding(f)` (from the first touch to the end of the slide, hops and the
get-up included), `waitDone(f)`, `ploughed(f)`, `opened(f)` (the three waits are over), `canGetUp(f)`, `handsOff(S, f)`,
`keepLife(S, f, ticks)`. Step 2 adds `canTakeOff(f)`, `fullPrice(f)`, `takeOffPrice(f, v)` and `getUpPrice(f, v)`; the meter is
`SimFlee.meterOf(f)`.

`handsOff` is true while they skid with LT down and not flat from a fall (from the touch, before the dig can bite, and in a
hop), while they get up or take off, and for `graceTicks` after a dig, a get-up, a take-off or a brake in a hop has given them control. **The core
blocks no blow and no catch: Encounter obeys it.** Shots are not its business.
Encounter asks it only while the body is sent. The ticks after control it counts itself (live ones, ended by an attack), so
the `graceTicks` part of `handsOff` is read by `skid_check` alone.

Fields to read, never write (`f.skd`): `open`, `dig`, `down`, `at`, `free`, `stopT`, `fallT`, `fell`, `no`, `upTick`; step 2's
`offT`, `flyT`, `offVx`, `sink`, `openOff`, `tired`, `armed`.

## Step 2: the take-off and stamina

`takeOff.enabled` and `stamina.enabled`, each off; a setup's `"takeOff"` and `"stamina"` set them for one match
(`S.takeOffOn`, `S.staminaOn`, both only with the ways on). With both off, step 1 behaves and hashes exactly as before.

**The take-off.** A let-go with the stick pushed up (`stickDeg` or more above level, `stickMin` or more) under `speed` is a
take-off instead of a get-up. A stick already up at the throw counts only after it has been seen not up (`f.skd.armed`), and
until then `open` `takeoff` isn't said.

1. The let-go is tick 1: `f.skd.offT` counts the ticks left on the ground, the ground takes no speed (`Body.grip` 0), LT is
   ignored, and the core calls `DirHands.leaves` through `SimDir`.
2. On tick `leaveTick` (4) `WorldContact.takeOffEnd` ends the journey (`journey_end` `takeoff`; the slide's damage, trench and
   record as at a skid's end, no heap) and they are free. `upTick` is that tick. A skid that runs out sooner leaves from there,
   with its own `journey_end` (`stop`, as a rule) and still no heap. **No take-off** if they are knocked out first, or the skid
   ends at a wall it meets fast or in water: the slide ends as any would. What was paid stays paid.
3. For `flyTicks` (15) `SimSkid.fly` moves them in place of the stick's flight: the speed the slide had along the ground
   (times the launch's traversal factor), `riseBh` up by `riseTick`, and the stick's up and down bending the path `bendDeg` at
   most, down as well (pushed down they fly lower than the rise, never into the ground). Charge and dash aren't read. Ground that
   rises into the climb lifts them. Anything that takes them (an exchange, a rush, a stun, a new send) ends it; a stun takes the
   climb's rise with it.

**Stamina.** One meter, 0 to 100: `vitals.json`'s wind with its own numbers. With the flee rules on it is their `f.fle`; with
them off it is `f.stm` (`SimFlee.meterOf`), which rests and runs out of breath and does nothing else of theirs. A way out is
paid for at once (`paid`): a take-off's full price goes by the speed at the first touch (`takeOffPrice`), a get-up's is that
over `getUpDiv`, and each falls evenly to `halfShare` of it from the way's line down to `takeOffHalfAt` or `getUpHalfAt`. The
get-up's curve reads `ways.getUp.speed` with a hurt leg too. Too little for a take-off and under the get-up line: up. Too
little for that too, at `getUp.alwaysBelow` or over: the fall, for `fallShare` of what was asked, or what there is. Under
`alwaysBelow` a get-up always works.

## Check

`sim/core/tools/skid_check.gd` (`SKID: N check(s) failed`): SK-1, SK-2, SK-3, SK-5, SK-6, SK-7 and SK-16 on skids set on levelled ground and on
real throws at tiers 1 to 4, each with its opposite case; the dig's numbers, the tumble, `open` and `close`, the kept presses
and their life, the held LT, hands off, the hop, the ways it could go wrong (a drop under a get-up, a hit-stop's press, another
way back to control, the ground's own hand-back, the time caps), the netcode digest, the same seed twice and a rewind in a dig
and in a get-up. Step 2's rows, its switches on by the setup: SK-4, the climb, the take-offs that never leave, SK-7's take-off
part, SK-8 and SK-18, and take-offs on real throws after the entrance with the trench on and off. Every tick in it is a live one. `-- --negative-control` sends no let-go edge and expects no get-up, no fall and no take-off.

## Edges

- **Before any slide** (a skip over water, a bounce or a slam ahead of the first skid) there is no skid yet: the air brake
  gives control back as with the switch off, and a held LT dashes as it does.
- **`open` with LT down** is said only once the dig bites, since the let-go that is read is a dig's. With LT up it says a
  press and a let-go would work.
- **A get-up into a wall** under `wallHaltBelow` halts there, up. Its boots step over a bump of a body height; ground still
  climbing a body height further on is a wall.
- **A knocked-out body** is never told `open`.
