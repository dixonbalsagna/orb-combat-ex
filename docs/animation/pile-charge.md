# Charged strikes in Pile-On, on the body

For Game Design's `docs/design/rulings-2026-12-20.md` §5, on Encounter's charge (3ce1cd569). Built (`docs/animation/pending/pile-charge/`). Render only; the sim is read, never written. Behind `charge.enabled`: off, `horde_charge` is never sent.

## What the player sees

| Moment | B | The right stick's strike |
| :--- | :--- | :--- |
| A tap (let go inside 4 ticks of the press) | the blow, as today | the blow, as today |
| Held, from tick 4 | the duel's held coil (`sn.charge_p`, `sn.charge_r`), loading | the chamber of the direction's charged piece, coiling (the Protagonist's toward stick keeps `sn.charge_drive_p`) |
| Full (the top stage the seat can reach) | the coil trembles | the chamber trembles |
| Let go at level 1 to 3 | a heavy from Combat's `brawl.heavy.held` pool, thrown out of the coil | the direction's charged piece, thrown from its own chamber |
| A charged slam at a broken body | the director's piece (`pressPiece`) | the director's piece |
| Spoiled by a pack blow | the hold is gone within 2 ticks and the flinch takes over | the same |

- No new poses. Everything is the duel's charge (`docs/animation/charge-plant.md`, `brawl-charged-release.md`).
- The load follows the Pile-On ladder (`stick.json`'s stages), so the body is loaded by stage 2 and trembles from whichever stage is the seat's last.
- A seat that moves or floats while holding keeps the charge's arms and torso and takes its legs from the walk or hover under it, as an air charge does.
- A release gives the hold up over 6 ticks into the blow, and it is gone before the blow lands, whether the blow is in reach or at the end of a lunge.
- Reduced motion: the pose at 60% and no tremble.

## How it is read

- `horde_charge` "start" (source "B" or "stick") starts the hold; the stick's direction is the seat's `input.rsDir` on that tick, which is the one the release throws.
- "release" (the level as text) ends it; the blow that follows is the ordinary `horde_blow` "start", so the juggle's press piece needs nothing new.
- "spoiled" cuts it.
- The tremble's "full" is read from `DirBeamMove.fullNow`. The stage flashes are VFX's and Audio's.

## The check

`_test_pile_charge` (in the push set), on the real sim with the switch forced on, both seats, B and a stick strike to the side: a tap draws nothing; the hold is up by tick 7 to 9, 16 to 19 units off where the body would be; a pack blow clears it; the released blow is a charged piece; a hand moves 25 units at most in a tick as the hold is let go (20 measured); no joint past its limit.

`--no-pile-charge` is the before.

## Not proven

- Not checked: a stick up or down hold, a hold while moving or floating, a release from range, the tremble at full.
- Looked at in a scripted web capture (before and after, one seat): the hold reads as arms drawn up and across against the stand's guard, from the ground and hovering, and the blow leaves it cleanly. At game size it is a small change; the charge's glow (VFX's) would carry more of it. Not judged by Orb.
- Combat: `brawl.heavy.held` for a charged B at a standing body is my reading ("held" is the charged one).
