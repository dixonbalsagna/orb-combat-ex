# A chase catch keeps him up, and B drives him down (park, 2026-11-30, re-cut on main 9c2cce86)

Game Design's ruling (`docs/world/ring-any-angle/game-design.md` 16b, `docs/design/power-scale.md` section 4), the EP's brief:
- On a neutral stick, a tap chase's catch never sends him down.
- Driving him down stays the player's choice: B at the catch, or the stick leaning down.
- Aimed candidates (a building, a prop, a mountainside) keep their scores on a neutral stick.
- It's the rally's rule (`DirRally.linkNoDown`, 10-26 item 32) extended to `chase.tap`. No new number.

**Re-cut (the EP's addition, 2026-11-30):** with B or a down tilt at a player's tap-chase catch, every candidate that doesn't go down (`uy` −0.3 or more) is struck, aimed or not. An aimed candidate that goes down keeps its score. In the first cut an aimed PROP SMASH won over the player's B or stick-down in 5 of 16; now it never does.

## Apply
On main 9c2cce86, and on main b612d92a (`chase.gd` and `rally.gd` are unchanged between them):
`git -c core.autocrlf=false apply chase-keep-up.diff`

| Patch | Owner | What |
| :--- | :--- | :--- |
| `chase-keep-up.diff` | Encounter | `rally.gd`: `linkNoDown(tilt, kind, tap)` and its two flags for a tap chase's catch; `DirRally.variety` strikes a down candidate with no target on a neutral stick, and anything not going down with B or a down tilt. `chase.gd`: `_catch` passes `tap`. The probe `sim/director/tools/chase_keepup_probe.gd` (with its `.uid`) |

## What it does
- **`DirChase._catch`** asks for the rule with `tap` = `DirChaseTap.on()` and the chaser a player (`A.ai == null`). The rally's own rule, with `rally.enabled` on, is as it was.
- **`linkNoDown`:** with the rally off, a tap chase's catch on a neutral stick (tilt 0), not B (the spike), sets `_noDownTap`.
- **`DirRally.variety`:** while `_noDownTap` is set, a candidate going down (its `uy` under −0.3) with no target of its own (`DirSwing._noTarget`: UPPERCUT, DRIVE DOWN, CRATER SLAM, SMASH ACROSS with no arrival, brunt or landing) scores −1000. So DRIVE DOWN and CRATER SLAM never win there.
  - An aimed candidate keeps its score, whatever its direction.
  - The flag is cleared with `clearNoDown`, in the same call.
- **`linkNoDown`, B or a down tilt:** with the rally off, a player's tap chase's catch with B (the spike) or a tilt of 4 to 6 (down-right, down, down-left) sets `_downTap`. While it's set, `DirRally.variety` scores −1000 for every candidate whose `uy` is −0.3 or more (level or up), aimed or not. A candidate going down keeps its score, aimed or not. Cleared with `clearNoDown` too.
- **The switch:** only with `chase.tap` on (`interrupts.json`; forced on by Camera's check). Off on main, so **the golden doesn't move:** parity passed.

## The probe (`chase_keepup_probe`)
**The setup:**
- `chase_rush_check`'s own harness: the real pad through the hub, the rig as Orb's build sets it, the chase tap and the arc forced on.
- After its send (B held, let go): four chase presses 55 ticks apart, seeds 1 to 8, the landmark swing forced off or on (`-- --swing=0|1`).
- **Modes:**
  - **X:** four X taps.
  - **Y:** four Y taps.
  - **B2:** the second press is B.
  - **down2:** the stick held down through the second chase.
- **Each chase launch** is printed with its name, aimed or not (`DirSwing._noTarget`) and down or not (his vertical speed just after it).

**The sends:** with the swing off, seeds 1, 4, 5, 6 and 7 send an UPPERCUT and 2, 3 and 8 a PROP SMASH. With it on, all eight send an UPPERCUT.

**(a) A neutral stick, X or Y taps.**
- **Never down after the fix, in all 64 chains.** Before it, the first catch after an UPPERCUT send was DRIVE DOWN, and the chain ended there at 1 catch (every UPPERCUT send, swing off and on).
- **After a PROP SMASH send: X 4 catches, Y 3,** where Y's price allows three chases from a full bar. Taps − 1 met. Before, the catches went UPPERCUT, DRIVE DOWN, UPPERCUT, DRIVE DOWN: down on a neutral stick.
- **After an UPPERCUT send, the catches are aimed: a PROP SMASH into a prop. Counted:**
  - swing off, 5 seeds: X 2 catches then a STAY, Y 3;
  - swing on, 8 seeds: X 2, Y 2.
  - These are the "aimed catches excepted and counted": a prop that answers back ends the chain at 2 or 3, section 4's base aim.

**(b) B at catch 2: down in 16 of 16** (swing off and on, 8 seeds each), always a DRIVE DOWN.
- First cut: down in 11 of 16. After the five UPPERCUT sends with the swing off, the aimed PROP SMASH outscored the down send, and B sent him into the prop. The re-cut strikes it.
- The chain ends at that catch: no catch after it.

**(c) The stick held down through catch 2: down in 16 of 16,** always a DRIVE DOWN (first cut: 11 of 16, the same five).
- After a PROP SMASH send (swing off, seeds 2, 3 and 8) the chain goes on once the stick is let go: two more UPPERCUT catches on a neutral stick, 4 catches in all. After an UPPERCUT send it ends at 2 catches, as before.

**(a) is unchanged by the re-cut:** the X and Y rows are byte for byte the first cut's, swing off and on.

## Proof
Main 9c2cce86 with this park, through `tools/godot-run.sh` with a fresh data folder, below normal, at most two Godot jobs.

| Run | Result |
| :--- | :--- |
| `chase_tap_check`, `ending_check` | **0 failed** each |
| parity | **exit 0, golden check passed** |
| `chase_keepup_probe` | the rows above (before: the same probe on 9c2cce86 alone) |
| `validate.js`, both ratchets, the determinism lint | 0 errors (339 files); 365 against 365, and 0; clean |
| **Camera's `chase_rush_check`** | **1 failed** with this park; 130 of 130 without it. The re-cut's output is identical to the first cut's. See below |

**Camera's check: one row past its limit, and why.** The park changes 10 of the check's 20 rows, because its catches now keep him up.
- **Better:** five 1-tap rows' jolt falls (0.023 to 0.006, 0.020 to 0.006 and the like), since the catch no longer drops him into a late opening. The energy model's seed 2 with four taps catches 3, where it caught 2.
- **Within limits but higher:** seed 1, 20 after the send, 1 tap, jolt 0.017 to 0.048 (plain limit 0.10); seed 2 with four taps, 0.006 to 0.036 (0.10). He stays up, and the picture opens again later, at tick 255 and tick 371.
- **Over its limit:** "energy model, base, seed 1, 20 after the send, 1 taps, share 0.7": **a jolt of 0.048 (tick 255, an opening) against the energy model's 0.03.** Same cause: the chase's catch sends him up, not down, so the fight opens into a split 180 ticks later.
- **It's Camera's limit and their opening's ease.** Nothing in this park touches the camera. It can't land until Camera has eased that opening or entered the row as a known ceiling.

The re-cut's runs (`chase_tap_check`, `ending_check`, `chase_rush_check`, parity, the probe) are on main 9c2cce86 with the re-cut diff. The validator, ratchet and lint rows are the first cut's; the re-cut adds four lines to `rally.gd` and no data.

## Records
`docs/director/runs/9c2cce86/chase-keep-up/` (first cut) and `docs/director/runs/9c2cce86/chase-keep-up-recut/` (the re-cut: the gates and both probe runs)
