# Parked: the auto-target setting, written to the record and checked end to end

Controls, 2026-12-20, on the EP's brief (Encounter's auto-target off, `b81b561d0`; Game Design `rulings-2026-12-19.md` section 8.4). **Nothing new in the game's code: `w13-target-clicks` already writes the bit.** This park is the check.

## The answer for UI

**The setting keys are `auto_target` and `auto_target_p2`** (on unless set off; true is auto-target on). They are UI's own rows (`docs/ui/pending/target-clicks-ui`), and Rendering's grant in that park sends them to `SimInputHub.set_auto_target(on, slot)`. Both stick clicks together flip the same setting. The hub writes `SimIntent.targetManual` (bit 30, a level in the second word) as `not auto_target_of(slot)`, for each human seat, while `switches.targetClicks` and the right stick's switch are on. Off, the record is what it was.

## The patch (one new test file; `git -c core.autocrlf=false apply --whitespace=nowarn`; 0 CR)

`auto-target-write.patch`, sha1 `741cc9395ee4`: `sim/input/test/auto_target_manual_test.gd`. **Order:** after `w13`. It needs nothing else.

## What the test shows (6 checks on Orb's state and on main's data, 0 failed)

- In a Pile-On with a body one body height in front and the kept target on, a light blow with auto-target on is taken by the game (`horde_target` press, then the blow); with it off the same press swings at the air (`horde_blow` air) and the game picks nobody.
- The setting is per player: player two off, player one on.
- The record carries it (bit 30), and a predicted tick keeps it (`NetSession.predictWord`, w13's patch for Netcode).

## Not run

The Settings row itself and the host handing the saved value to the hub at start (Rendering's grant and UI's row); a real pad; the stick clicks' own flip through the real hub is `target_clicks_test`'s.
