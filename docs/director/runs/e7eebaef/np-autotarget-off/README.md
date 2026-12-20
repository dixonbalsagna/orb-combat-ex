# Auto-target off (Pile-On's kept target)

Encounter, 20 December: Game Design's `docs/design/rulings-2026-12-19.md` §8.4 (Controls' question), on the kept target (`interrupts.json` `target.enabled`). Auto-target off is the player's own setting, `SimIntent.targetManual` (bit 30). Nothing writes that bit yet: Controls' stick-click layout will. With it unset nothing changes. It applies after the beams park (`docs/director/pending/np-c-beams/`).

## What it does (`sim/director/horde.gd`, `sim/director/outside.gd`)

With auto-target off (`DirHorde.manual(A)`), the game never picks a target for that player. Pointing, the clicks and the hold's take still pick, since each is the player's own act.

- **A fall:** the player's target becomes nobody, with the change's sound (`horde_target` "fall", keys ""), and no new pick. The same goes for a target lost without a fall (`_hold`).
- **A kept press on its way to the fallen body is dropped,** with its cue (`horde_blow` "air", "kept"). There's no step to a body within 1.5 bh.
- **A press with no target** takes only the enemy pointed at (step 1). Otherwise it swings at the air and turns the fighter (step 5). A hold of it then takes the enemy faced and flies (hold to go), so the row "0 holds that go nowhere" stands.
- **Off with it:**
  - step 2's enemy-on-you-first: past the reach, the target is kept and the press swings at the air;
  - steps 3 (near) and 4 (in front);
  - Team Battle's ease across (`DirOutside.focusAcross`: the player's own rival).
- **A kept target in reach** is hit as before.
- `DirHorde.wouldPick` (the view's read) follows the same order.
- **The price, as GD says:** a player who never clicks swings at an enemy in front of them until they point. It's a setting a player chooses, on unless set off.

## The patch

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `np-autotarget-off.patch` | `sim/director/horde.gd`, `sim/director/outside.gd`; `sim/director/tools/horde_check.gd` (T47) | Encounter's |

No data or schema change.

## For the EP to route

- **Controls:** write `targetManual` from the stick clicks' setting (layout 1). Until then this is dormant.
- **UI:** the setting's row and its words (GD's "you choose every target yourself").

## The rows (horde_check T47, the kept target on, each against auto-target on)

- **A fall:** on, the fall's pick (the body in front); off, nobody, said once (`horde_target` "fall", "|1|0").
- **A press with no target,** a body 1 bh in front: on, it's taken; off, a swing at the air, and no target.
- **The player's own picks stand:** a right-stick flick left takes the body on the left, and a kept target in reach is hit.
- **Past the reach** (17.8 bh), with an enemy 1 bh in front: on, the enemy on you is taken; off, a swing at the air, the target kept.
- **A kept press whose body fell,** a body 1.2 bh behind: on, it steps to it; off, it's dropped and said, and the player has nobody.

## Also in this park

- **`DirHorde.jugOk(M)`**, a public alias of `_jugOk` for Tools' flash clips (`render/tools/flash_capture.gd`), so a rename never breaks them.
- **`beamTouch` reads the stream's chain alone.** Simulation's fix (fb4a2c310: `SimBeamSeg.dist` counts a lone segment's flown stretch) closed the near-shooter gap, so the straight-line test goes; on a bent stream it counted bodies the stream never passed.

## Gates

On fb4a2c310 (today's main) with the patch:
- `git apply`: clean, and on top of Controls' w13, w14 and sig-off-face as well. 0 CR bytes. No leaked paths.
- **Unset, nothing changes.** 12 AI matches: a duel on the default world (with no key and with `"walls": false`), gen 2 and field planet 7; Pile-On on the default world and on field planet 7; seeds 4 and 12345; 3,600 ticks each. Every gameplay hash at 1,200, 2,400 and 3,600 ticks matches clean fb4a2c310, line for line, on main's data and in Orb's state, with no script errors.
- horde_check `--only=t13,t14,t15,t39,t40,t41,t43,t44,t45,t46,t47`: 84 checks, 0 failed on main's data; 85, 0 failed in Orb's state (`--trial`).
- `outside_check.gd` (Team Battle's hits across): 0 failed.
- The full horde_check: 452 checks, 0 failed on main's data; 454, 0 failed in Orb's state.
- The data job: 43 steps, 0 failed.
