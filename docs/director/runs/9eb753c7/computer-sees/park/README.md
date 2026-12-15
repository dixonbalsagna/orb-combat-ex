# The computer sees every charge

Encounter, 2026-12-13; run 2026-12-14 to 15. **Ready for main, after [charge-chase](../charge-chase/):** `computer-sees.patch` and `grant-tools.patch` apply on `04cfa6272` with charge-chase's two files under them, and every gate passes ([runs.md](../../runs/a9fec23b/computer-sees/runs.md)).

**Order:** [charge-chase](../charge-chase/), this, then the hold that's always a charge, then [own-ending](../own-ending/). Game Design's ruling: [rulings-2026-12-13.md](../../../design/rulings-2026-12-13.md), section 8. Behind `grabCharge`: off on main. It can land on main whenever it's gated. None of the three reaches Orb's copy before QA has read them together.

## What changes for the player

**Your blow stays as it is. The computer learns to see it coming.**

| | Before | At Medium and Hard, now |
| :--- | :--- | :--- |
| You hold B in a brawl | It sees it after 14 ticks | The same |
| You hold the right stick in a brawl | It never sees it | It sees it from stage 2, 28 ticks |
| You charge from a distance, or your charge outlives a brawl | It never sees it | It sees it |
| **What it does at Medium, when it answers** | A grab in reach, or else a slip, a step back or a guard | A grab in reach, or else **always a slip as your blow arrives,** and then it punishes you |

- **How often it answers at Medium is the same:** never your first hold in 5 s, 30 in 100 for the second, 60 for the third.
- **B and the stick are counted apart,** so mixing your hands isn't a pattern.
- **Easy doesn't change,** and Hard keeps its mix of answers.

## How it's built

- **It's the same question the computer already asks about B,** with the same chances and one draw for each hold.
- **Outside a brawl it only decides while you hold.** It does something about it when the blow comes, so a charge from range doesn't make it stand and wait.
- **A hold that leaves one brawl and goes into the next is one hold:** counted once, drawn for once.
- **The stick counts from stage 2 as the game shows it,** not only by its clock. The first run found the computer deciding on the very tick the stick reached stage 2, before the game had marked it as reached and full. It chose a grab, and a full charge always beats a grab, so it was hit in 4 tries of 11. Now it waits for the game's own stage 2.
- **Its memory** is six numbers at the end of the director's own list for each fighter. They're only written at a level that sees, with the switch on, so main's hashes and the golden shouldn't move.

## Data

`ai.json` `grabCharge`:
- `holdOther.medium` is now 1 / 0 / 0.
- `sees` is new: which levels see every charge, and `stickFromTicks` 28.

**Mine** (`computer-sees.patch`): `data/director/ai.json`, and `ai.gd`, `brawl.gd`, `stick.gd` and `grab_charge_check.gd` in `sim/director/`.

**Tools** (`grant-tools.patch`): `sees` in the schema, four bad-data cases, and the block they need in the sample data. `validate.js` and its self-test pass. It lands in the same commit: the schema refuses `sees` without it.

## Rows, in `grab_charge_check`

- **Medium, always answering:** B and the stick, full, planted at range and carried out of a brawl; and the stick to stage 2 in a brawl. The blow meets nothing.
- **Medium, never answering:** no slips, and the blow hurts.
- **The stick let go before stage 2** is never answered or counted.
- **Easy:** a charge planted at range is never answered.
- **The hands** are counted apart.

In these rows the computer plays freely, so sometimes it stops the player before the release. Those tries are left out, and a row fails if fewer than a quarter are left.

**Still to write:** a charge planted beside a dodging rival. That needs the hold rule, so it goes in that patch.

## To watch

- **In a brawl, about a third of its answers are grabs** (holdGrab share 0.35), for B as before and now for the stick. A release during the grab's wind-up beats it, as it always has. If the player learns to let go early against a grab, the computer pays.
- **Computer matches with the switch on move at Hard only.** In Orb's state, 8 computer matches at each level: Medium plays exactly as before, and Hard runs a mean of 9.5 minutes against 8.9 (8.1 to 10.6, against 7.5 to 10.9). The Hard computer now sees the other one's charges.
- **The computer walks in and swings while you charge,** as before. If it's better at that than at slipping, the rows won't show it. QA's charge-only players will.
