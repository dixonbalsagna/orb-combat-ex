# Why a "roof send" flies longer with plain_fight on (18 December)

Encounter, from the EP's note on Animation's row (65c1ef57e): in Orb's state with `plain_fight` on, the staged send was still 51.9 units up at tick 60, so the row now allows 120 ticks.

## Answer: intended, and not a roof send

- **What the row stages:** `render/anim/tools/anim_check.gd` `_hz_fall_run` fells a pack body 60 units ahead of seat 0 with a heavy (weight 3), the roof switch on. It tries seeds 7, 11, 21, 39 and so on until a send's head turns high (over 30), and reads that one.
- **The planner never offers a roof send there,** with `plain_fight` on or off. The candidates are PROP SMASH, UPPERCUT, DRIVE DOWN, SMASH ACROSS, TREE LINE and BUILDING SMASH, and there's no ROOF SMASH. The row's high head comes from whatever send it found, not from the roof's arc.
- **The cause is the biome candidates' flavour by role.** With `plain_fight` off, the sender gets the hero's flavour: seat 0 is the Protagonist, at care 0, so the role decides. That's +2 on the biome sends (PROP SMASH, TREE LINE). With it on, `_persOf` is "" and the flavour is gone. Game Design's rulings-2026-12-18 section 1 rules exactly that: "the biome candidates' flavour by role" goes neutral.
- **On seed 39 that flips the pick:**

| Seed 39, heavy, roof switch on | Scores (best first) | Pick | Body at tick 60 |
| :--- | :--- | :--- | :--- |
| `plain_fight` off | TREE LINE 32, UPPERCUT 30, BUILDING SMASH 27 | TREE LINE | landed |
| `plain_fight` on | UPPERCUT 30, TREE LINE 30, BUILDING SMASH 27 | UPPERCUT (it wins the tie) | 882 units up, 946 at tick 90 |

- On seeds 7, 11 and 21, PROP SMASH wins either way, 2 points lower with it on (40 against 42, 34 against 36, 36 against 38). Their heads don't turn high, so the row passes them by both ways.
- Fall flight off and on read the same.

## Verdict

- **Intended under section 1.** A neutral fighter's launch has no hero bonus for the biome sends, so where the bonus decided it, another send wins. Here an uppercut flies much higher and longer than a tree-line send.
- **Not a fault in `plain_fight`.** Nothing reads the roof or the flight differently.
- **For Animation (the EP to route):** the row's label says "sent over a roof", but on these seeds no roof send is offered. If the row means the roof's arc, it could take only a send the planner picked as ROOF SMASH (`DirHorde.roofWhyForTests` and `roofWhyLog` give the pick and the reason), with a house in reach staged. Then its landing time wouldn't hang on which ordinary send wins a tie. Its 120-tick allowance is fine as it stands.

## How it was read

Animation's own push set (`anim_check --set=push`) in a scratch copy of a2a2f5a3d in Orb's state, run twice: as is (`plain_fight` on) and with `DirPlainFight.setForce(0)`. A scratch print gave the planner's line (`launch_plan`) for each staged send, and the body's height at ticks 60 and 90. Nothing in the repo changes.
