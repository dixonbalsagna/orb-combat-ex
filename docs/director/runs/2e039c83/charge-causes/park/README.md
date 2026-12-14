# Letting go of B always throws it, and every charge lost outside a brawl says what took it

Encounter, 2026-12-13. Built and tested on `2e039c831`, where full-mark and stick-charge have landed. All of it is behind `grabCharge`: off on main, on in Orb's copy. Run record: [runs.md](../../runs/2e039c83/charge-causes/runs.md).

    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/charge-causes/charge-causes.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/charge-causes/grant-qa.patch

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `charge-causes.patch` | Encounter | `sim/director/`: `brawl.gd`, `stick.gd`, `bands.gd`, `blast.gd`, `beam_space.gd`, `driver.gd`, `exchange.gd`, `zip.gd`, `tools/grab_charge_check.gd`; and the event's line in `docs/director/brawl-c2.md` |
| `grant-qa.patch` | **QA** | `qa/godot/charge_trace.gd`, `combat_core.gd` |

They land together: without QA's, its tools print the new causes badly.

QA's finding: a charge held outside a brawl could end with only a debug line. Game Design ruled on it in [rulings-2026-12-13.md](../../../design/rulings-2026-12-13.md), sections 1 and 4, and this follows both. All of it is behind `grabCharge`, off on main.

## Letting go always throws the blow

If a player lets go of B on the exact tick a brawl takes the charge, the blow now goes, as if they had let go in that brawl. Before, it was thrown away. The stick's already went.

**Between the first flash and full,** it lands at the strength it had reached and the price stays paid, as any B let go in a brawl does. Outside a brawl it's a tapped heavy with the price back. Game Design confirmed both (section 4, corrected in 2d00663ec).

| B let go as a brawl takes it, at | Before | Now |
| :--- | ---: | ---: |
| Under the first flash | 0 | 55.2 |
| Between the first flash and full | 0 | 76.7 |
| Full | 0 | 92.1 |

**Against their flight strike, nothing lands yet.** They fly off again 3 ticks after they arrive, before the blow can land. [charge-chase](../charge-chase/) is for that.

## What each ending says

It's the event a brawl's charges already use: cue `windup`, text `end`, with a number `k` and a `reason`. One loss is said once.

| `k` | When | `reason` |
| :--- | :--- | :--- |
| **2**, broken | The rival did it, while it was held | `stagger` (from a blow or a shot), `launch`, `beam`, `caught` |
| | The rival stopped it after it was let go, on its way in | Any of those, or `shot`, `his signature`, `his flight strike`, `his blow` |
| **3**, lost | A stagger with nobody's blow on it | `stagger` |
| | The case nobody foresaw. QA counts one as a fault | `on the way` |
| **4**, met nothing | Let go out of reach, or the rival was gone by the time it arrived | `reach` |
| **0**, new | The player did it | `dodge`, `guard`, `burst`, `another attack`, `driver`, `own flight strike`, `transform`, `taken back` |
| | The match ended | `ko` |
| **1**, thrown | A stick charge that stopped a flight strike | `flight strike` |

- **Why a new number, 0:** at 3, the pad would buzz "Charge lost" at a player who had just dodged on purpose.
- **`his signature`** is the one Game Design wants counted: the rival's signature starts, and a blow already let go is dropped. What happens hasn't changed, only that it's named. More than 1 in 50 released charges and it goes back to them.
- **The stick's old second message is gone.** A stick charge planted at range and then staggered used to say "late" as well.

## Who reads this event

Six readers: Audio, VFX, the HUD, the controller rumble, Animation, and QA's two tools. The rumble is tested in the rows. The rest is from their code: **nobody has looked at a picture or listened.**

| Reader | 0 | 2 | 3 | 4 |
| :--- | :--- | :--- | :--- | :--- |
| **Audio** | Stops the hum | Stops the hum and the wind-up's sound | The same as 2 | Stops the hum |
| **VFX** | Takes the hand's ring off | The ring breaks into four pieces | The ring fades | Takes the ring off |
| **HUD** | Nothing | A grey cross on the button | A grey ring | A grey dash |
| **Controller rumble** | Nothing | "Charge broken" | "Charge lost", B only | Nothing |
| **Animation** | See below | The same | The same | The same |

- **New for the player:** the HUD's mark, either hand, and B's buzz. Both are what a charge lost in a brawl does now.
- **The stick's buzz** comes from its own cue, `stick_refused` "taken", as in a brawl. It's sent with a 2 and never otherwise.
- **The hum and the ring** are told to stop. Today nothing tells them to when the charge is lost out here.

## For Animation to check against charge-carried

**The worry: this event could cut short the "I heard your press" pose.**

- `on_windup` in `anim_fighter.gd` stores the time of every `windup` cue, an `end` too. The press pose (`_ack`) ends as soon as that time is newer than its own start, with the note "windup".
- So an `end` on the tick a press is acknowledged ends the pose at once. It takes a player who presses another attack while holding a charge, when that press has to wait. The event's reason is then `another attack`.
- The snap's miss pose and the pre-strike pose read the same time, the same way.
- A brawl does this today. Outside one it's new.
- If it matters, the press pose could ignore an `end`. That's Animation's call and Animation's file.

**It may also help their fix.** Their patch cuts the planted pose when a charge is taken. This event comes on that tick with the cause: their "grab" is `caught`, and stagger, dodge, guard and burst have the same names here.

## For Game Design: a hold that never becomes a charge

QA's scripted player (Easy, the right stick, walking in) counts 31 of 156 holds as "gone with no word". I traced all 31, and none is a lost charge. The player pushes the stick beside a rival who's dodging or running, or in one case neither, and the game starts one of its planned exchanges, such as "dodge and counter". The hold is spent on that blow, mostly within 7 ticks, so no charge ever starts. The player is left holding the stick for nothing. It's old behaviour and not part of this patch, but it's one hold in five in that match.

## Grant

**QA** (`grant-qa.patch`, on top of stick-charge's). **It has changed since QA's yes.** Both tools, `charge_trace.gd` and `combat_core.gd`, now also print the reason after "stopped by a blow", because the rival's doings moved from 3 to 2. As before, the 0s print as "dropped himself", the stick's causes by name, and a flight strike it met as met.

## Rows, in `grab_charge_check`

- **A row for each ending,** for B and the stick, planted at range and carried out of a brawl. Each is said once, with its number, its reason and what the pad gets, and nothing is left over. Every reason in the table has a row.
- **B let go on the hand-over tick:** under the first flash, between it and full, and at full, into a brawl the rival starts and into their flight strike. Each lands what the same release lands a tick later. Between the first flash and full, one tick is worth a little more, so those rows allow that much.
- **No row for a brawl the player starts.** That takes another blow of theirs, which already ends the charge as `another attack`, and that has its own row.
- **The control:** let go in reach, or from far off, the charge is thrown and never called lost.
- **Five faults put back, all noticed:** a launch called lost; the stick's old "late" left in; B thrown away on the hand-over tick; every stagger blamed on the rival; a stop on the way in that says nothing.
- **What it costs:** about two and a half minutes more in CI's `grab_charge_check`, by this PC's clock.
- The check forces some endings, because they're hard to play into: `caught`, `transform`, `on the way`, `his blow`, and a signature while the charge is held, which needs C5 switched off.
