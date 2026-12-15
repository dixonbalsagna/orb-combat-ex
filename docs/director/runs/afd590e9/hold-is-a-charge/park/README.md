# Ready for main: a hold is always a charge

Encounter, 2026-12-13 to 2026-12-15. **Run and gated.** All mine, no grants. Behind `grabCharge`: off on main, on in Orb's copy. Game Design's ruling: [rulings-2026-12-13.md](../../../design/rulings-2026-12-13.md), section 7. Section 3 of the same file: this can land on main behind its switch, and Orb's copy waits for QA's joint read.

**Order:** [charge-chase](../charge-chase/), [computer-sees](../computer-sees/), this, [own-ending](../own-ending/). The first three parks' six files apply in order on `2dab433f0`, alone or after the whole Pile-On speed bundle.

**The record:** [runs.md](../../runs/8ffa4ac8/hold-is-a-charge/runs.md).

## What you press and what happens

You press beside a rival who's dodging or running, with B or the right stick.

| You | Before | Now |
| :--- | :--- | :--- |
| **Let go early** (the stick inside 12 ticks, B inside 10) | One of the game's planned exchanges starts on the push | It starts as you let go |
| **Keep holding** | The same exchange starts, and your hold is wasted | You plant and charge where you stand, at half speed |
| **Let go of that charge** | | It's the charge's own blow, never a planned exchange: 3 body heights, or 6 when full |

In QA's scripted match it was 31 holds in 156 that got wasted.

- **If they stop dodging while you wait,** it's an ordinary brawl, and the hold charges in it.
- **An opening counts from the push,** so a flick keeps its riposte. A hold lets it pass.
- **A free blow at a buried rival isn't lost to the wait.** Their burial stands still while the game tells a flick from a hold, at most 12 ticks.
- **X and Y don't change,** and neither does the computer: its matches play the same to the hash with this in and out.

## What the runs found

- **Every check passes** in main's data and in Orb's state: the charge check, the stick check, the golden check, determinism, replays, rollback, fights, beams, the Pile-On and the five strike checks.
- **Five faults put back, each caught:** 22, 14, 2, 4 and 2 rows fail.
- **One fix, to the check only.** The rows' rival began its dodge or run on the press's own tick. On 2 seeds of 5 the game then read a plain brawl, so B's switch-off control said 3 planned exchanges of 5, not 5. The rival now starts 2 ticks before the press. The game's code didn't change.

## For QA to look at

**While the player is being read, up to 12 ticks, the rival's own attack waits.** The middle band's lunge already does this. It's new beside the rival, and it happens on every B or right-stick press that would start a planned exchange. If that gives the player too much, it will show in their damage taken.

## What isn't drawn

Nothing new is shown for those first ticks. From a distance there's a crouch. Beside the rival there's only the "I heard your press" pose, if it plays. The planted pose and the pad's tick come when you plant, as from a distance. **Nobody has looked at a picture.**

## Rows, in `grab_charge_check`

- **Held, B and the stick,** beside a rival dodging, running and standing: 50 tries each, 10 in CI. All charge and no planned exchange starts.
- **Let go** at 3, 6 and 10 ticks, or 4 and 8 for B: the exchange starts on that tick.
- **The charge let go** is its own blow.
- **An opening** of 6 ticks, flicked and let go at 9, is still the same exchange. Held, it passes.
- **A buried rival,** pressed 34 ticks into a window of 40 and let go 9 later: still the free blow.
- **X and Y:** nothing moves.
- And section 8's row: a charge planted beside a dodging computer is seen too.

## Files

- `hold-is-a-charge.patch`: `sim/director/bands.gd`, `brawl.gd`, `exchange.gd`, `stick.gd` and `tools/grab_charge_check.gd`. It applies after charge-chase's and computer-sees's files.
