# The throw: right stick toward, held to the top, on a rival on the ground

Encounter's draft of 22 December 2026, taken over by Combat the same day; Encounter reads it before it lands. Game Design's [rulings-2026-12-22.md](../../../design/rulings-2026-12-22.md) sections 4, 7, 8 (item 3) and 9; Combat's [the-throw.md](../../../combat/the-throw.md) section 5; Controls' [the-throw-press.md](../../../controls/the-throw-press.md); QA's [throw-acceptance.md](../../../qa/throw-acceptance.md). **Behind `fullSend.groundThrow.enabled` in `data/director/stick.json`, off.** The dig-in (LT on the ground) isn't here: it's Simulation's and World's.

## What it does

| The rival | Toward, held to the top stage |
| :--- | :--- |
| Within 1 bh of the ground and not flying: up, staggered, lying down or getting up | Thrown along the ground, 20 degrees to the ground ahead, at every tier |
| The same, with a building ahead that the send can reach, its near wall within 10 bh of the thrower as the stick is let go | Into the building, as today |
| The same, with the wall further off | Along the ground. The slide breaks the building if it gets there |
| In the air: over 1 bh up, sent (bouncing and sliding too), dropped, juggled or popped up. Also over the sea, or buried | Across, as today |
| Just thrown, and not up and in control since | Across, as today |

- **The height is the throw's own number,** `upBh`. Right stick down has another, `airBh`, also 1. So 2 bh is a one-line change to the data, and the check's rows follow it. Section 9 says what would bring 2 back.
- **Lying down counts only with `grabCharge.enabled` on** (`interrupts.json`; on in the copy's settings, off on main), because its `outlivesBrawl` keeps the hold alive when he falls. Without it no full hold reaches a downed rival at all, throw or not.
- **The angle is taken from the ground as it lies when the blow lands,** not from level: its slope over the next 2 bh. It's never less than 5 or more than 45 degrees below level.
- **"In control"** is a tick on which the rival is free and unstunned, or in a brawl and able to strike. Only a throw takes it away, so no other send bars the next throw.
- **On the ground counts at either moment:** as the stick is let go, or as the blow lands. The sea, a crater and "just thrown" are read as it lands.
- **The 10 bh is measured from where the thrower stood as the stick was let go,** because a held strike closes in after that.
- **Trees and mountains don't take this press.** Only a near building does.
- **The computer never makes this press, and Pile-On's blows go another way,** so both are the same to the bit with it on.
- **Quick flicks, shorter holds, up, down, away and B are as they were.** A full B wins over the stick.

| Key | Value | Is |
| :--- | :--- | :--- |
| `enabled` | false | the switch |
| `upBh` | 1 | how far off the ground a rival still counts as on it |
| `deg` | 20 | degrees to the ground ahead |
| `slopeBh` | 2 | how much of the ground ahead gives the slope |
| `fromLevel` | 5, 45 | the least and the most degrees below level, whatever the slope |
| `buildingBh` | 10 | how close a building's near wall must be to count; 0, never |

## The patches

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `ground-throw.patch` | `sim/director/` `stick.gd`, `launch.gd`, `melee.gd`, `brawl.gd` (one line), `swing.gd` (two places), `horde.gd` (three slots' numbers); `data/director/stick.json`; `sim/director/tools/ground_throw_check.gd` and its `.uid` (new); `sim/director/tools/full_send_check.gd` (holds the throw off for its own rows) | Encounter's |
| **`ground-throw-2.patch`, on top of it** | `stick.gd`, `brawl.gd`, `melee.gd` (comments only in the last two); the two checks | Encounter's |
| `docs/tools/pending/ground-throw-ci/ground-throw-ci.patch`. It replaces `grant-tools-schema-ci.patch` here | `tools/schemas/director-stick.schema.json`; `.github/workflows/ci.yml` | **Tools'** |
| `grant-trial-row.patch` | `tools/trial-switches.json` (the row that turns it on in Orb's copy); `net/tools/trial.gd` (one arm, so the network checks know the row) | **The Executive Producer's and Netcode's (a grant)** |

The first three land together, in this order. The trial row goes in when Orb's copy should have the throw.

**What `ground-throw-2.patch` does:**
- **The two-fighter count is back to its baseline, 364.** The line it counted read the running exchange straight from `S.dirS.ex`. It now asks `DirBrawl.exOf`, the director's one place for it.
- **A blow that sends nobody leaves nothing behind.** Once it's over, "the rival was on the ground" and where the thrower stood are cleared. The check has a new row for it.
- New comments say "they".

The cue `stick_full_send` says family `throw` for it, building or not. Haptics has no row for that word and plays the one it plays for `across`.

## What Combat changed in Encounter's draft

| Change | Why |
| :--- | :--- |
| `buildingBh` 10, and the check's rows at 9 and 11 bh | Game Design's new number |
| **`brawl.gd`, one line, a grant from Encounter:** a full hold let go beside a rival **lying down** arrives as its own blow | An exchange that starts on a downed rival is a planned one, so the stick's full blow never lands and "lying down counts" couldn't happen. Only this press, only with the switch on. Encounter said yes on 22 December |
| `swing.gd`: the world doesn't turn for this throw | The turn is for sends through the air. A body going along the ground stays on the line it was thrown on |
| `melee.gd` and `launch.gd`: the slope is read before the turn is planned (`DirLaunch.throwLine`) | The planner reads the ground on the line a turn will **end** on. He meets the ground two ticks later, so the draft sent 7 of 24 throws 6 to 9 degrees off. Buildings are still planned with the turn, as today |
| `upBh`, the throw's own number | Game Design's section 9: it was played at 2, counted, and set to 1 for the first copy. `airBh` also decides what right stick down does, so it isn't shared |
| `fromLevel` | At 45 degrees of rise the draft's angle pointed 25 degrees up, off the bank |
| Pile-On is left out of the switch itself | The draft wrote its three numbers there too, though the throw can never happen |
| Where the thrower stood is kept only for a full hold toward, and used once | The draft kept it at every release, so a match with a quick flick differed with the switch on |
| "In control" also counts a brawl he can strike in | Otherwise a rival caught as he rose could stay unthrowable for a whole brawl |
| The check: lying down is held only until the blow has him; new rows for buried, popped up, slopes, B, a taunt, the computer and Pile-On | It forced him down on every tick, so the blow could never land |

**Where it meets the aimed smash** (`aimed-smash/`, Pile-On only): both patches add lines to `DirLaunch.chooseLaunch`, in different places, and slots to `horde.gd` (80 to 82 here). `_fullSend` is only touched here.

## State

**Final, 22 December 2026.** It applies to cc3548e54 with `git apply`. Every run below is from these patches, on trees built from a clean checkout. `full_send_check.gd` was the last file changed, after the big runs, and was run again by itself.

| What ran | Result |
| :--- | :--- |
| Off against today, 18,000 lines of state | The same to the bit |
| The throw's check, full size: main's settings; the copy's settings; the copy's on World's full stack | 40 of 40, three times |
| The same, CI's size: main's settings; World's full stack | 38 of 38, twice |
| Buildings, near wall within 10 bh | 10 of 10 go into it (7 of 7 on main's settings, where the planet offers only 7) |
| 24 throws on World's full stack | 14, 23, 36 and 59 bh at tiers 1 to 4. Nobody stops dead |
| Full send, stick, stick lunge, strike stages, launch cone, Controls' press test, throw off | 0 failed |
| Full send, stick, stick lunge, Controls' press and two haptics tests, **throw on,** the copy's settings, full stack | 0 failed |
| Grab and charge, CI's size, **throw on,** the copy's settings, full stack | 338 rows, 0 failed |
| Saved, played on, put back and played again at six moments of a real throw, every tier | 24 of 24 the same. Losing the "just thrown" mark is caught |
| Netcode's rollback check with right-stick bots, throw on | Passes. It isn't known whether its bots ever threw |
| Tools' trial row check, with the third patch | 54 rows fit |
| **With `ground-throw-2.patch`:** the throw's check, CI's size, main's settings; the two-fighter count | 39 of 39 (the new row fails with the rule taken out); 364 against 364 |

**World's full stack** is trench-by-force, trench-paths, trench-nose, stay-down and slide-out (b7087dad388c, `endBelow` at 900), with their grants.

**It doesn't need World's parks to land.** Without them he still goes along the ground, but he hops off his own trench and can stop dead at tiers 3 and 4 ([the-throw.md](../../../combat/the-throw.md) section 6).

**Not checked:** a person pressing it, and the same press late in a match. The computer never makes it.
