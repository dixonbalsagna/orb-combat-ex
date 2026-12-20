# NP slice C, part 2a: charged strikes in Pile-On

Encounter, 20 December, the lead build for milestone NP items 3 to 7: Game Design's `docs/design/rulings-2026-12-20.md` §5, its charged strikes. Beams follow as their own park. This one applies after the slam-honesty park (`docs/director/pending/np-slam-honest/`). The switch is `horde.json` `charge.enabled`, off on main and in Orb's state today. With it off a press throws at once, as before, and nothing changes.

## What it does (`sim/director/horde.gd`)

- **B and the right stick's strike are held, and thrown at their release.** A press from a free seat with no blow in hand starts a hold instead of a throw. It's cue `horde_charge` "start", source "B" or "stick".
  - While it's held it climbs the fight's one ladder, `DirBeamMove`'s strike stages: 12, 28 and 46 live ticks, the stage cues (`stick_stage`) as its flash, and its ki checks. Nothing new is on the pad: it's the hold that already exists.
  - When it's let go, the level is the stage reached, cut to what the seat can pay. The fight's price is paid then (stick.json's levels over the quick's: 1, 2 or 3 ki). It's cue `horde_charge` "release", text the level.
  - Another press during a hold lets the held one go now, and that press is kept behind its blow.
- **The level sets the blow** (§5's table):

| | A quick strike or a tap of B | Level 1 | Level 2 | Level 3 |
| :--- | ---: | ---: | ---: | ---: |
| Worth | the stick 2.5, B 6 (`blow.worth`) | 6 | 9 | 12 (`charge.worth`) |
| Weight | the stick a medium, B a heavy | a heavy | a heavy | a heavy |
| A heavy break's launch | half (`plannerShare.heavy`) | half | 0.75 | whole |

  - A heavy goes through a bruiser's guard, as it does today.
  - The level rides with the blow to its contact, so a press kept behind it is its own.
  - A charged slam takes Animation's charged slam piece (the slam pool's second).
- **A pack blow that lands spoils a hold** (the seat's flinch), as it spoils a blow in flight. Nothing is thrown and no ki is spent. So does the seat going down, stunned or taken. It's cue `horde_charge` "spoiled".
- **The launch's share** (`juggle.plannerShare`) applies on the juggle's break path only, so with the juggle off a heavy fall launches whole, as today. Slice B launched every heavy break at full force, though the data's note said a heavy's share is half; this fixes that gap (the EP's ruling, 20 December).

## The patches

Apply in this order, after the slam-honesty park:

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `np-c-charge.patch` | `sim/director/horde.gd`; `sim/director/tools/horde_check.gd` (T44) | Encounter's |
| `grant-horde-data.patch` | `data/fight/horde.json`: the `charge` block (`enabled` false, `worth` 6, 9, 12) and its note | Encounter's file in practice; the numbers are Combat's |
| `grant-tools-horde-schema.patch` | `tools/schemas/fight-horde.schema.json`: `charge` | **Tools' (a grant)** |

## For the EP to route

- **Game Design (or Combat): level 3 and power.** The fight's ladder gives a fighter's hold as many stages as its power allows (`DirBeamMove.stageCount`): 2 at base, 3 from about 62% power at tier 1, or from tier 2. So in Pile-On at tier 1 with low power, a charge tops out at level 2, as a fight's does. Is that wanted ("the one ladder that exists"), or should Pile-On reach level 3 at any power?
- **Animation, Audio and UI:** `horde_charge` is a new cue ("start" with source "B" or "stick", "release" with the level, "spoiled"). The ladder's own stage cues (`stick_stage`) are the flash, as in a fight.
- **A B tap now throws at its release** with the switch on, a tick or two after the press. The hold needs that: a press can't know yet whether it will be held.

## The rows (horde_check T44)

- **Off (the control):** B is thrown at its press, with no `horde_charge`, and spends 6.
- **On, staged holds on a bruiser** (full power, so three stages): a B tap spends 6 and pays nothing; held 14 ticks, 6 and 1 ki; held 30, 9 and 2 ki; held 50, 12 and 3 ki. A quick stick strike spends 2.5; held 30, 9 and 2 ki. Each hold is said (`horde_charge` "start") and thrown at its release.
- **A spoil:** a pack blow that lands at tick 20 of a 40-tick hold spoils it. Nothing is thrown and no ki is spent.
- **A heavy break's launch** at plannerShare: a tap 0.50, level 1 0.50, level 2 0.75, level 3 1.00.
- **A two-seat run** (seed 5, 40 s, the charge and the juggle on): 13 holds, 13 released, 0 spoiled, none open at the end; 51 slams.

## Gates

Gated on c6888debe: f0c230c2f with the slam-honesty park, which then landed unchanged as cf0fbb346. On today's main, 349281e6c, the three apply clean and give the gated files byte for byte.
- `git apply`: clean. 0 CR bytes. No leaked paths.
- **The switch off changes nothing.** 12 AI matches: a duel on the default world (with no key and with `"walls": false`), gen 2 and field planet 7; Pile-On on the default world and on field planet 7; seeds 4 and 12345; 3,600 ticks each. Every gameplay hash at 1,200, 2,400 and 3,600 ticks matches clean main, line for line, on main's data and in Orb's state, with no script errors.
- horde_check `--only=t39,t40,t41,t43,t44`: 19 checks, 0 failed on main's data; 20, 0 failed in Orb's state (`--trial`).
- The full horde_check: 439 checks, 0 failed on main's data; 441, 0 failed in Orb's state.
- The data job: 43 steps, 0 failed.
- On today's main (with Simulation's juggle change, 349281e6c), with the ceiling park after it: the juggle rows t39 to t45, 22 and 23 checks, 0 failed; the data job, 43 steps, 0 failed.
