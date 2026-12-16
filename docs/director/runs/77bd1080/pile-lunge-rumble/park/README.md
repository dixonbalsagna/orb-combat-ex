# Ready for main: a Pile-On lunge says its close, so the pad can surge

Encounter, 2026-12-15. Controls' spec: [pile-lunge-rumble](../../../controls/pending/pile-lunge-rumble/README.md). This is my half. Controls' half (the pad's mapping in `sim/input/haptics.gd`) comes once this is in.

## What changes

In Versus, an attack that carries you across a gap gives a short surge on your pad. In Pile-On the lunge moves you the same way, but the pad stays still until the blow lands. Now the lunge says so at the press, and Controls can map it.

- **The cue:** `horde_lunge`. Its actor is the seat who pressed, its text the gap in whole body heights (`"2"`, `"6"`), and its source is empty.
- **When:** at the press, on the tick the blow starts, after `horde_blow` `start`. Only a lunge with a wind-up says it (a gap past 1.5 times the contact offset, 87 units). A step in says nothing.
- **Once a lunge:** nothing more is said as it flies.
- **Not a `rush` event.** Views and sounds start things from `rush`, and a Pile-On lunge mustn't. The lunge still sends none.
- **Only seats.** The pack never says it.
- **Hold to go** (off in Orb's state too): when its flight arrives, the hold's blow is thrown the same way, so a lunge with a wind-up says it then as well. Controls' 200 ms gap on the surge covers the `horde_hold` `go` before it.

Nothing in the state changes. A cue is for the views; it isn't in the state hash.

## The files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `pile-lunge-rumble.patch` | Encounter | The cue in `DirHorde._throwAt` (4 lines), and `horde_check`'s T27 (14 rows) |
| `grant-audio.patch` | Audio | One line in `audio/data/horde_cues.json`: `horde_lunge` is silent (the blow's start on the same tick already plays its whoosh). Without it Audio's Pile-On check fails its row "every horde cue the sim sent is in the data" |

Land them together. Both apply on f87bd6e5e.

## Results

The full record: [runs/77bd1080/pile-lunge-rumble](../../runs/77bd1080/pile-lunge-rumble/runs.md). In short:

- **horde_check:** 306 rows, 0 failed, on main's data, and 307, 0 failed, in Orb's state. All three planted faults in the cue fail T27 rows, and leaving out Audio's line fails Audio's row.
- **How often:** a minute of hard pressing gives 47 to 54 lunges, 24 to 36 of them across 3 body heights or more (Controls' minimum for the surge).
- **The readers:** Audio's, Effects', the pack's drawing, haptics, barks, co-op, the calm and target-frame checks, the animation push set, and the HUD in both states all pass. In Orb's state Audio's check has the same 7 rows red as it has without the change.
- **Gates on main's data:** parity, determinism, cross-process (hashes unchanged), fights and rollback all pass.
