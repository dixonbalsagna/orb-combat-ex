# NP slice A: every blow has a line, and tougher by wave (Pile-On)

Encounter, 20 December, the lead build for milestone NP items 3 to 7: Game Design's `docs/design/rulings-2026-12-20.md` §3 and §1, as GD folded in Combat's numbers (`docs/combat/runs/1b946194/pile-on-numbers/park/pile-numbers.json`). Two switches in `data/fight/horde.json`, `knock.enabled` and `toughByWave.enabled`, both off on main and in Orb's state today. With them off, nothing changes. Slices B (§2: the break, the juggle, the slam, on Simulation's juggle core) and C (§4 and §5) follow.

## What it does (`sim/director/horde.gd`)

- **§3, the knock** (`knock.enabled`). A blow on a pack body that doesn't fell it sends the body away from the attacker along the blow's line, and it reels as before. That covers a face press, a right-stick strike and a shot.
  - **The bearing** is the line's. With depth off it's inside the 20° ground-plane cone.
  - **The rise** is its own (Combat's numbers, taking Encounter's first values): a face button 8°, a right-stick up strike 45°, a down strike −45°, toward level.
  - **On a standing body** (within `standBh`, 0.5 bh, of its floor) the ground takes the down: it slides level along the ground the whole way, following it.
  - **The distance:** `knock.bh` by weight (0.3, 1, 2 bh) over `knock.ticks`. A shot knocks along its shooter's line, a bolt as a light and a charged shot as a medium.
  - **The stick's direction** is kept from the press (`T_KDIR`, or `T_KBUF` behind a blow in hand), because in Pile-On the stick's own pending strike is cleared at the press.
  - **The air keeps its height through the reel:** a reeling pack body already holds where it is (a probe found no sink at 500 up), and the knock is a point rush, so no hit drops it.
  - **A building in the way:** the knock is a sent body. When the walls parks land, `DirWalls.stopShort` goes on it with one line, in whichever lands second.
  - GD's send table (1/2/3 bh at 900/1,300/1,800, rising 35/35/25°) and the 0.5 bh pop are "§3's sends", under `juggle.enabled`, so they come in slice B.
- **§1, toughness by wave** (`toughByWave.enabled`). A body arrives with `toughByWave.worth` by kind (fodder 6, speedster 8, bruiser 12) × (1 + 0.1 for each wave after the first), at most ×2 (from wave 11).
  - With two players it's × `twoMul` (Combat's 1.25), and the count grows as today.
  - The doubled worths and the 1.25 sit under the switch, so with it off `pack.<kind>.worth` and `pack.twoPlayers.toughMul` stay as they are, and so does the game. Combat's numbers file says to lay them in under the switches.
- **§1, the bruiser's guard** (the same switch). From `guard.fromWave` (3), a bruiser that isn't winding up takes a blow from in front at `guard.share` (½).
  - "In front" means the attacker is within `frontDeg` (Combat's 60) of its facing, either side.
  - A heavy, a charged shot, and any blow from the side or behind go through whole. With slice C, so do a charged strike, a beam and a slam.
  - It's said three ways: cue `horde_guard` "front"; the landed blow is a hit of kind `guard` (Audio's); and `DirHorde.guardUp(S, M)` reads the state (Animation's pose), the names they built on.
  - A pack body faces its mark, so with two players the second can strike its back.
  - A shot's own hit comes from the blast code as kind `blast`; only a face or stick blow reads as `guard`.

## The patches

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `np-a-knock-tough.patch` | `sim/director/horde.gd` (115 lines in, 3 out); `sim/director/tools/horde_check.gd` (T37, T38) | Encounter's |
| `grant-horde-data.patch` | `data/fight/horde.json`: the `knock` and `toughByWave` blocks, both off | Encounter's file in practice (the EP, 20 December); the numbers are Combat's |
| `grant-tools-horde-schema.patch` | `tools/schemas/fight-horde.schema.json`: both blocks, and `byWeight` and `byWeightInt` | **Tools' (a grant)** |

**It lands after `docs/director/pending/fallen-air-row/` (T36)**, as the EP set the order. It's cut on main cae626ba3 with that row applied, so horde_check's SECTIONS reads `t35`, `t36`, `t37`, `t38`. CI's Orb-state horde check is split in two (`tools/horde-split.mjs`), and T36, T37 and T38 fall in half a by themselves.

## The rows (horde_check)

- **T37, the knock** (on; staged bodies 12 bh up, worth 100 so nothing falls; read at the knock's cue).
  - X, Y and B are sent 22.5, 75 and 150 away along the line at an 8° rise.
  - The stick up rises 45° and the stick down −45°; the stick toward is level. A bolt is sent 22.5 at 8°.
  - The stick down on a body standing on the ground slides it the whole distance, its end on the floor.
  - Through every reel no body sinks below where it was knocked to.
  - The row takes the weight the blow landed as. On main's data a diagonal stick strike from the middle band is the light lunge; in Orb's state, a medium.
  - Off (the control): the light lands, nothing is sent, and it reels where it stood.
- **T38, toughness and the guard.**
  - On, two seats: fodder 7.5, 8.3, 11.3 and 15 at waves 1, 2, 6 and 11 on. Speedster 10 to 20, bruiser 15 to 30. Capped at ×2 by wave, then ×1.25 for two seats.
  - Off: the kind's worth as before.
  - A real first wave with two seats arrives at 7.5 each.
  - The guard's rule: from in front ½; at 50° above, ½; at 70° above, whole; from behind, a heavy, wave 2, or winding up, whole.
  - A real light from in front of a wave-3 bruiser spends 0.50. It's guarded and said, a hit of kind `guard`, and `guardUp` reads it.

## Gates

Built and first gated on 6e03f88b4, then re-cut on cae626ba3 with the fallen-air row. Between the two, no game code changed: only Animation's horde poses and Combat's juggle pools, both inert until `juggle.enabled`.
- `git apply`: clean on cae626ba3 with fallen-air-row applied. 0 CR bytes. No leaked paths.
- **The switches off change nothing.** 12 AI matches: a duel on the default world (with no key and with `"walls": false`), gen 2 and field planet 7; Pile-On on the default world and on field planet 7; seeds 4 and 12345; 3,600 ticks each. Every gameplay hash at 1,200, 2,400 and 3,600 ticks matches clean main, line for line, on main's data and in Orb's state.
- horde_check `--only=t37,t38` on 6e03f88b4: main's data 14 checks, 0 failed; Orb's state (`--trial`) 15 checks, 0 failed.
- The re-cut, `--only=t36,t37,t38`: main's data 18 checks, 0 failed; Orb's state (`--trial`) 19 checks, 0 failed.
- The data job on the re-cut: 41 steps, 0 failed (the split's `horde-split.mjs` puts t36 to t38 in half a).
- The full horde_check on 6e03f88b4: main's data 413 checks, 0 failed; Orb's state (`--trial`) 415 checks, 0 failed.
