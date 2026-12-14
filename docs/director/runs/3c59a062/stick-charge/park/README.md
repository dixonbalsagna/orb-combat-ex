# Parked: a right-stick charge outlives the brawl, like B's

Encounter, 2026-12-13, **second version**. It goes on `f53caca62`, where [full-mark](../full-mark/) has landed. The first version was built and tested on `3c59a062e`. Game Design's ruling: [rulings-2026-12-13.md](../../../design/rulings-2026-12-13.md) section 1, on Orb's "heavy charges too easy to interrupt".

**When a brawl ends around a held right-stick charge, the charge now goes on.** The rival boosting away, a flight strike, or the two drifting apart no longer stops it. Same switch as B's (`grab_charge`: off on main, on in Orb's builds), and no new number.

    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/stick-charge/stick-charge.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/stick-charge/grant-qa.patch

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `stick-charge.patch` | Encounter | `sim/director/brawl.gd`, `stick.gd`, `tools/grab_charge_check.gd`, `tools/stick_check.gd`, and the counts in the checks' README (planner-cost and brink-fair each added one) |
| `grant-qa.patch` | **QA** | `qa/godot/charge_trace.gd`, `combat_core.gd`: they read the new reason |

Either can land without the other.

## What's new in the second version

**A right-stick charge held from a distance is taken in when the rival starts a brawl.** QA's pilot caught it being lost.

- You hold the right stick from range, so you plant and charge. He closes in and starts a brawl. **Before:** your charge was gone on that tick, with no blow on you, and the stick was told "late". **Now:** it goes on in the brawl, at the same clock and stage, and lands what it does there.
- **It's an old fault,** as old as the planted charge (29 November), and it's in Orb's copy. B was always handed in; the stick was left waiting. The first version of this patch handed the stick in only when its charge came out of an earlier brawl.
- **In QA's own match** (seed 1, Easy, stick, walking at him): 4 charges refused as "late" before, none after.
- Only `stick-charge.patch` changed. `grant-qa.patch` is the one QA said yes to.

## What you press and what happens

| Hold the right stick in a brawl, then | Before | Now |
| :--- | :--- | :--- |
| He boosts away, or you drift apart | The charge is gone, and you're still holding the stick | It goes on at half speed. Let go and it closes in |
| He comes at you with a flight strike | He hits you | Your charge meets him and stops him |
| You were charging from a distance, and he starts a brawl | The charge is gone | It goes on in the brawl |
| He starts a new brawl with a light | His light hits in full, and nothing is thrown | His light does under a third, and your charge lands |
| His heavy, his grab before you're full, or his medium before tick 28 | Nothing left to stop | It's stopped |
| You dodge, guard, burst or boost away | Gone | Gone |

- **Same clock and stage.** The stages come on the ticks they would have in the brawl, and it lands for the same damage: 39.6 at stage 2.
- **Same reach as in a brawl:** 3 bh at stage 2, 6 bh at stage 3. Past that it meets nothing. A fighter at base power only has two stages, so drifting apart (a brawl ends at about 4.5 bh) and letting go at once misses. You have to close some of the gap first.
- **It's paid for once,** and it never goes off by itself, as in a brawl.
- **A beam held on RB** already lived through a brawl's end, with or without the switch. Now a check says so.

## Three things to know

- **The flight strike.** A charged stick strike already stops a flight strike when it's held in open space. So a carried one does too. B's charge only takes the light through its armour. If Game Design wants the stick to behave like B there, it's a small change.
- **His dodge.** On main, a rival who dodges away while you're still holding a charge counts as a miss, and you're open for 0.33 s (`power-scale.md` section 2). With the switch on, that dodge is only him flying off, so the charge goes on and you aren't open. A dodge timed to your release still makes it miss, and you're open. `stick_check` has both now.
- **Nothing was drawn.** When B's charge outlived a brawl, no cue said so, so Animation drew an idle fighter and the pad was silent. Both hands now send the existing `charge_plant` cue, with source `carried`. Animation's planted pose and the pad's one light tick follow from that. **No picture has been looked at.**

## The label

The wind-up's end still says 3 for "lost", because Audio, UI and VFX read that number. Its `reason` now says which: `stagger`, `taken back`, or `brawl` and how it ended, such as `brawl left` or `brawl flight`. QA's two readers print it. A stick charge dropped or let go out of reach outside a brawl is named in `charge_trace.gd` too.

## The checks

17 new rows in `grab_charge_check`, which CI runs on main's data. The three for a planted charge, one at each stage, all fail on the first version of this patch. Each rule has its control with the switch off. The beam's control is a heavy landing on the same hold, which ends it.

**Seven faults put back, all noticed:** the stick never carried; its clock started over; its reach always full; a second wind-up in the new brawl, which loses the armour; a dropped charge that leaves its request behind; the label without its reason; a send that keeps the charge. The last one got past the first version of its row, which compared the game's list with itself. The row now has the ruling's own list.

**The check also runs in Orb's full state now,** with `--trial`. It named no mode, so it played a Pile-On there and 55 rows failed. Two rows needed more than that: one expects main's switch to be off, and one was staged a tick too tight.

## The proof

- **Switch off, nothing moves.** 8 computer matches of two minutes on three planets: the same hash every 5 seconds, old code against new. **The golden didn't move** and `parity.gd` is clean.
- **Switch on, computer matches don't move either.** The same 8 in Orb's full state: the same 192 hashes. The computer never had a charge outlive a brawl in them, so this is a person's rule in practice.
- **Rollback** passes with the trial's switches on, with the right stick on, with the computer driving, and in Pile-On.

## Gates

All clean. On main's data: `parity` and the golden, `two_states`, `fights`, `replay_xproc`, `fork`, `beam_trial`, `horde_check` (288), `horde_lone`, `hold_answer`, `press_decides`, `chase_tap`, `sigafter`, four rollback setups, desync, `determinism`, `anim_check`'s push set, Audio's `brawl_check`, and the eight pad and haptics tests. In Orb's full state: `grab_charge_check`, `horde_check --trial` (289), rollback in Pile-On, Audio's `brawl_check`. And 15 of my stick, strike and charge checks on both: all pass. `stick_check` had one red row in Orb's state, the dodge above, which is this rule working. Its rows now name the switch they're about.

**The second version,** on its own: `grab_charge_check` (`--ci`) and `stick_check` on main's data and in Orb's state, `strike_stages_check`, `stick_lunge_check`, `flight_strike_check`, Audio's `brawl_check`, and three rollback setups. 12 computer matches play the same as without the patch, 4 on main's data and 8 on Hard in Orb's state. `parity`, `determinism` and `horde_check` weren't run again: the change is one branch that only a held right stick reaches.

The runs are in [runs.md](../../runs/3c59a062/stick-charge/runs.md).
