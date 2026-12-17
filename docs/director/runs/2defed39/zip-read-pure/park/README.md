# Reading a zip no longer writes to the game's state

Encounter, 2026-12-17, on the EP's ask. VFX found it: `DirZip.read(S, f)` is what Animation's `anim_zip.gd` and VFX's `zip.gd` call to pose and draw a flight strike. On a fighter whose zip slots hadn't been sized yet, a read grew the fighter's hashed `f.act.dirI`. So a view changed the sim's hash (determinism `--intro`, seed 2, from tick 60). VFX guards it on their side; this closes it at the source, for every reader.

## Why

`DirZip._g`, the zip's getter, sizes the slots before it reads, and `read()` is all `_g`. Of the director's getters, the zip's is the only one that sizes on a read; the others return 0 past the end. The sim itself never calls `read()`.

## The fix

`read()` returns `{}` when the fighter's slots are shorter than the zip's, before it reads anything. Unsized means not zipping (the phase would read 0 once sized), so the answer is the same, and nothing is written. The sim's own reads and writes size the slots when they always did, so main's hashes don't move.

## The row

`flight_strike_check`, `_readPure`:
- A fighter whose slots were never sized reads `{}`. Its slots are still 0 long after the read, and the state's hash is the same.
- A zipping fighter reads the same twice, and the state's hash is the same.

## Results (main da9afa078, one Godot run at a time)

| Run | Result |
| :--- | :--- |
| `flight_strike_check`, the row without the fix (the negative control) | 1 failed: the read grew the slots to 387, and the hash moved |
| `flight_strike_check` with the fix | 0 failed |
| Parity | golden check passed |
| `replay_xproc_check` | Hard 73ea32118c5d533a, Easy 95bcdab8c4e55050, Medium ea377f00d52091ca: main's |
| Determinism | passed |
| `anim_check --set=push` (Animation's zip reads) | 0 failed |

## The file

| Patch | Owner | What |
| :--- | :--- | :--- |
| `zip-read-pure.patch` | Encounter | `sim/director/zip.gd` (`read`) and `flight_strike_check`'s row |

It applies on main (2defed397).
