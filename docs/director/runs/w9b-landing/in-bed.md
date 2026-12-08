# Parked: a director line never leaves a body inside the ground (golden; the mood window)

Encounter, 2026-12-06, on the EP's brief: "probe the floorlift tick and fix whichever side is wrong". It was found in the mood window's first read (`floorlift_check`'s fight row: a lift of 7.61 against 7.5).

## What the probe found

The case is seed 6, ticks 2913–2914, a locked brawl pair on a lake bed under the water floor.
- **Tick 2913:** a clinch parts, through `DirGrapple._apart`. It moves the Protagonist 60.25 sideways (48784 → 48723.75) and doesn't touch his height. The bed there is 12.0 higher, so he ends the tick **12.0 inside the bed**.
- **Tick 2914:** the core's ground clamp pops him out, 12.0 in one tick. The brawl's pull then moves him to where the water floor is 4.4 higher, so the check read a 12.0 rise less 4.4 of floor climb as a lift of 7.61.
- **Where it isn't:** the core's floor rule is right (7.5, with no floor climb at an unchanged place). The brawl's own steps are guarded by `DirWater.held`.
- **But `held` has the same gap:** under the water floor it holds a body at his height, judged where he stands, so a step that moves him along a rising bed can also leave him inside it. The check's new rows show both.
- **It's not new:** this is on main. The mood window only changed the sample.

## The fix

- **`DirGrapple._apart`** moves each body through a new `_slide`: onto the ground at the new place if it's higher, as his own step would walk him up it. Under the water floor he's held at his height, but never inside the bed (`DirWater.held`).
  - `_apart` takes `S`; its three callers pass it.
- **`DirWater.held`** gains `x`, the place the line puts him (default: where he stands). Its result is never under the ground there.
  - The brawl's four moving lines (`_giveStep` twice, `_stepIn`, `tellTick`) pass their new x.
  - Every other caller keeps where he stands.
- **It changes nothing but this fault:** the new floor (ground) only applies when he would otherwise end inside the ground.

## The check (`floorlift_check`, Encounter's)

- **Two new rows, "in the bed":** on the fight row's ring, a body on the bed under the water floor, where the bed rises the whole way.
  - A clinch's parting (`DirGrapple._part`) moves him away from his rival, up the bed.
  - A step in (`DirBrawl._stepIn`) moves him toward his rival, up the bed.
  - Each must end with him not inside the ground.
- **The fight row counts the bed's climb like the floor's.** The part of his rise up to the ground where he ends is solid ground carrying him, not the floor's rate.
  - With the fix, the parting puts him on the bed, and the brawl's pull then shifts him 0.3 along it, so he ends 0.1 over the bed after a 10.2 rise onto it.
  - The original fault still fails: he was inside the bed where his tick began, and the pop happens there.

| Patch | What | sha1 | sha256 | Lines |
| :--- | :--- | :--- | :--- | ---: |
| `in-bed.patch` | `sim/director/grapple.gd` (`_apart`, `_slide`, the three callers), `sim/director/water.gd` (`held`), `sim/director/brawl.gd` (four calls), `sim/director/tools/floorlift_check.gd` (`_inBed`, its two rows, the bed's climb) | 0f02679ee4e7086b18dffe614cfbf649c183544c | bc022e7b8a966ca539b1d01f570e4ed675459143fdc6c4411de20143e742fa83 | 93 added, 13 removed |

- **To apply, at the repo root:** `git -c core.autocrlf=false apply in-bed.patch`.
- It's cut on main de96cf66, with no CRLF lines and no paths. It applies on HEAD, and after `w8-medium-nohuman.patch`, with the tested bytes.
- **Order in the mood window:** `w8-medium-nohuman.patch`, then this, then `grant-tools-mood-chains.patch` and `mood-r1-r2a.patch`.

## Proof (scratch exports of de96cf66)

| Tree | `floorlift_check` |
| :--- | :--- |
| main + the check's rows only (the control) | **2 failed:** the parting leaves him 8.322 inside the bed and the step in 4.858. The fight row passes on main's sample |
| main + this | **0 failed:** both rows 0.000 inside. Fight row: largest lift 7.50. The controls still catch: the table 15.81 and 53.17, the moves 59.44, the fight 75.00 |
| the mood window's first tree + the rows and the bed's climb, without the fix | **3 failed:** both rows, and the fight row's 7.61. The bed's climb doesn't hide the fault |
| the whole mood window (noHuman 12 + this + R1/R2a) | **0 failed** |

- **My other CI rows on main + this:** `match_end` and all 19 others pass.
- **Golden: it moves.** The `held` part alone moved the composed intros and the matches (mirror-hero-flip seed 2 from tick 6840), so golden matches meet this fault. It lands in the mood window, which Simulation certifies once.

Records are in `docs/director/runs/de96cf66/in-bed/`.
