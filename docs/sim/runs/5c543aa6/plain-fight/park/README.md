# plain-fight: pillar 5 out of the fight, sim/core's part (Simulation, 2026-12-18)

EP brief of 2026-12-18 (ADR 0014 and its amendment; Game Design's `docs/design/rulings-2026-12-18.md` sections 1, 6 and 6.1). Grant: `sim/core/forms.gd`, `mood.gd` and `damage.gd`, for these reads only. Cut on HEAD 74cd8da56. It lands as one set with Encounter's `plain_fight`, Combat's `plain-fight-witness` (the `guardFill` data, its schema and the rows check) and Tools' row.

With Encounter's switch `plain_fight` on (`DirPlainFight.on()`), sim/core feeds nothing in a fight from destruction or people. Off is today's game, byte for byte.

## The patches

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `plain-fight.patch` | f6e2894f | `sim/core/forms.gd`, `sim/core/damage.gd`, `sim/core/mood.gd`, `docs/architecture/forms-core.md` (section 7b) | Simulation's, under the grant |
| `plain-fight-stub.patch` | 266767ca | new `sim/director/plain_fight.gd` | **A stub of Encounter's file, replaced on landing.** It reads nothing and is off unless a test holds it (`setForce`). Drop it when Encounter's park lands with this one |

Both apply on HEAD with `git apply`, alone or with Combat's patches. 0 CR bytes. The schema line for `guardFill` is Combat's (`grant-tools-schema.patch`).

## The rule, in one line

With `plain_fight` on, every `SimDamage.hit` in the guard family (the defender's stance, as `hit()` reads it, is the guard, and the hit doesn't ignore the stance) adds `guardFill` × dmg × m to his Witness at once, where m is the hit's own multipliers before the stance factor. At the tick's end, each `guard_break` cue on that tick takes back, once, the fill of its blocker's last guarded hit before the cue, floored at 0. A reversed heavy sends no cue and keeps its fill. A hit that ignores the stance never fills.

- **The cue's actor is the blocker; its target is the one who broke the guard** (mood.gd reads it so). Two places send it: the brawl's blocked heavy (`brawl.gd`) and a blocked zip heavy (`zip.gd`).
- `guardFill` is read from `forms.json` `branches.witness` (0 to 100; absent reads as 0, and then a guard fills nothing).

## What else changes with the switch on

| Where | With it on |
| :--- | :--- |
| `SimForms.wrecked` | Returns at once: no wreck fills Witness, and none takes from it (his own) |
| `SimForms._pick` | A Witness form adds no care |
| `SimMood.tick` | The casualty impulse is off |
| `SimDamage.hit` | Menace's damage and composure aren't read |

Unchanged: the pick, the Witness form's damage and launch bonuses, Trial and every other gain. The tick's guarded hits wait in a static list on `SimForms` for the take-back. It's emptied every tick and never hashed.

## Gates (all on this cut; `docs/sim/runs/74cd8da56/plain-fight/gates.txt`)

**Switch off, every hash and golden is main's** (HEAD against the park with Combat's data):
- parity: 90 ok, 0 FAIL, golden passed;
- render determinism, plain and `--intro`: passed;
- `replay_xproc_check` in both states, with its negative control. Main's headers are 0ab1a7d5 / 030aadec / 94504f7c; Orb's state 427bb4c7 / c13c68fe / 8eb7ff12, as before;
- rollback (six CI setups) and desync (eight): all pass, negative controls included;
- 10 AI matches (duels, forms on, a field world, Pile-On, Pile-On with forms): every gameplay hash, every 1,200 ticks, the same as HEAD's, in both states;
- all 32 render gates pass.

**Switch on, at the data's 0.002, what moves:**
- Main's data: only the four forms duels, from the first 1,200 ticks (forms state is hashed). All four still take Trial at II.
- Orb's state: the same four. Witness is taken at II in 3 of 4 (1 of 4 with the switch off). In seed 4 Trial now wins, because the wreck fill that gave it Witness is gone.
- Nothing else moves: forms are off in both states' data, menace and composure are 0, and nobody dies.

**Also:**
- **The rules probe: 12 of 12 in both states.** Among its checks:
  - the loader reads 0.002;
  - a guarded heavy and light fill in proportion;
  - a stance-ignoring blow and an unguarded one fill nothing;
  - a break's take-back: his break, the rival's, an old cue, two blows then a break;
  - care, meters and casualty each way.
  - In real AI brawls, Witness never rose on a tick his guard broke after one guarded blow: 1 such tick on main's data, 2 in Orb's state. It rose on all 289 guarded ticks with no break.
- **Combat's `witness_rows_check`: 13 of 13 in both states.**
- **The CI data job: 41 of 41**, with Combat's data:
  - the two-fighter ratchet holds at 361 against 365;
  - the city-AI lint has nothing over its baseline.
