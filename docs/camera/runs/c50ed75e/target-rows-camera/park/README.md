# target-rows-camera: two checks that read wrongly on Orb's build state (Camera, 2026-12-12)

Checks only, both Camera's files, no grant; the camera doesn't change. It applies on main by itself, or on top of windup-nod, focus-ease and hard-starts, in any order.

## 1. `target_frame_check` names its camera

Four of its 36 rows failed in Orb's state.
- **Three** (near, change, far) judged the calm camera by the ordinary camera's rules, because the check never said which it meant and Orb's data turns the calm one on. The check now sets it: the ordinary camera. The calm one keeps its target by its own rule, which `pile_calm_check` reads (97.9% in Orb's state, against a line of 95%).
- **One** (pair) put its enemy out of reach. With the grabs on (`grab_charge`), a lunge reaches 15.6 body heights, not 17.8, and the enemy stood 17.2 away. The camera was right to let go of a body no press could reach. The row now stands its enemy just inside whatever the reach is; on main's data that is where it always was.

## 2. `horde_view_read` crashed on every tick with fall-flight on

It kept a list of five bodies, and fall-flight makes nine. The error skipped the rest of each tick's reading, so it never read a jump, and its seam rows said "0 crossings". The list now has a place for each body.

**I had called those seam rows stale in my focus-ease report. That was wrong: they were crashing.**

**Keep it for now.** The two-player calm camera needs what it reads and nothing else does: two players, a second one joining midway, and either of them off the picture. I'd retire it when that work brings its own rows.

**One real failure is left, in Orb's state with two players:** an enemy within reach is off the picture for 19 ticks, against a limit of 15 (run 8). It belongs to the two-player work.

## Proof (results.txt)

| | Main's data | Orb's full state |
| :--- | :--- | :--- |
| `target_frame_check` | **36 passed** | **36 passed** (it was 32) |
| ...with the target's hold switched off | 13 fail | 13 fail |
| `horde_view_read --calm`, 12 runs | **72 passed** | 71 of 72, the one above; no errors (it was 13 failures) |

## Apply

    git -c core.autocrlf=false apply docs/camera/pending/target-rows-camera/target-rows-camera.patch
