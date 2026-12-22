# The throw under rollback

Netcode, 22 December 2026, the Executive Producer's ask. The other PC predicts the stick still held, the release of the throw reaches it late, and it runs those ticks again. Both PCs must end up with the same match.

| File | Is | sha1 |
| :--- | :--- | :--- |
| `throw-rollback.patch` | `net/tools/throw_rollback_check.gd` and its `.uid` (Netcode's) | `a73b41b35beb1843b03de1ebceef701986216d02` |
| CI steps | taken from Tools' own patch instead: `docs/tools/pending/throw-rollback-ci` (job `net-7`; the first choice, `godot-roll-render-c`, takes the throw's own check) | |

**It goes in with or after `ground-throw.patch`, never before.** The script names `DirStick.throwForce` and doesn't compile without it. The CI steps need the script.

## What it checks

Two rollback sessions with the LAN game's settings (input delay 2, at most 8 ticks ahead, a save every 2 ticks). No transport: the inputs are handed across by hand, so the release is exactly 7 ticks late.

| Case | Goes |
| :--- | :--- |
| Tier 1, a standing rival | along the ground |
| Tier 3, a standing rival | along the ground |
| Tier 3, a rival over the sea | across |

In each, the other PC first runs the release's tick with the stick still held, then goes back and runs the ticks again. The thrower's PC, the other PC and a third run that knew at once must agree on every tick's digest, the one send and its plan, the tick the slide ends, the whole state's hash and the ground along the line.

**Control** (`--negative-control`): the other PC hears the release and runs nothing again, with everything before it corrected as usual. All three cases must differ, and they do, from the release's tick.

## What ran

| Run | On | Result |
| :--- | :--- | :--- |
| The two CI lines as written, through `tools/gate.mjs`, from these patches and the throw's three | clean clone of `d1f31acf9` | 18 rows, 0 failed; control passed, 3 of 3 differ |
| The same check and control with `--trial` (every switch of Orb's state on) | clean clone of `6bfdbfbbf` | 0 failed; control passed, 3 of 3 differ |
| Content screen on the first row's tree, patches in | `d1f31acf9` | 0 failing hits |

The one change to the script between those two clones is a comment line. Each run also ends with Godot's note of 7 objects left at exit.

## CI room

| Job | Minutes on the last two full runs | Limit |
| :--- | :--- | :--- |
| `godot-roll-render-c` (3c): where the steps are put | 14.2 and 19.5 | 60 |
| `godot-roll-render` (rollback): the natural home | 22.6 and 28.3 | 45, budget 30 |

Each of the two steps took about a minute here; with the wait for a place on a busy PC, at most 2.5.

## Not covered

- **Staged.** Both fighters are held in place until the blow lands, on an open place the script picks. No real link.
- **Only a late release.** Not a late cancel.
- **World's `slide_out` and trench parks aren't in.** They change the slide. Run the check once with `--trial` on the tree that has them and the throw together.
