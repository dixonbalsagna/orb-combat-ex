# plain_fight's and the down grace's trial rows, as one park: plain_fight, then down_grace

Encounter, 18 December. The EP's ask, after QA's duel read (f469ecb7d) and Game Design's addendum accepting plain_fight's shorter duel (801babcea, rulings-2026-12-18 section 1.1).

## The rows

Both go at the end of `tools/trial-switches.json`, after `rest_lens`: plain_fight first, then down_grace.

- **`plain_fight`** (`data/director/plain_fight.json` `enabled`): "Fights read no towns, care or hero and villain roles: the computer heads at its rival or backs off by its own rules, without leading the fight to or from towns or leaning at walls, and a launch, a throw, a swing and a beam score the same whoever attacks."
- **`down_grace`** (`data/fight/horde.json` `down.lastGrace`): "In Pile-On, once your plate says NEARLY BEATEN you have two seconds before a blow can put you down: a blow that lands then is an ordinary hit. Each player has their own two seconds."

`net/tools/trial.gd`:
- `plain_fight` is a duel switch and Pile-On's alike. Its arm is `DirPlainFight.setForce(v)`, beside `landmark_swing`'s, and "plain fight" goes in the trial line's duel part.
- `down_grace` is Pile-On only. Its arm is `DirHorde.setGraceForce`, after `rest_lens`'s, and "down grace" goes in the line's Pile-On part.

## Order

- **The down warning is landed** (d8e5fd627; park copy [runs/52c808eb/down-warning](../../runs/52c808eb/down-warning/)), so the grace's row has its `down.lastGrace` key and its arm has `DirHorde.setGraceForce`. Before it landed, `trial-switches --check` failed on that key, as it should.
- **These replace** the row patches in the plain-fight and down-warning parks (now in [runs/5c543aa6/plain-fight](../../runs/5c543aa6/plain-fight/) and [runs/52c808eb/down-warning](../../runs/52c808eb/down-warning/)). Neither applies on today's main: the tips, lens and ground_depth rows landed since.

## Checks

On 0db371dba, today's main (with the down warning), with these rows: `node tools/trial-switches.mjs --check` passes (33 rows fit the tree, and Netcode's trial setup knows each), and its self-test passes, 17 of 17.

CI's data job: 41 steps, 0 failed, on 801babcea with the down warning's park and these rows. That's the same code as today's main with these rows: the landed down warning matches the park, line offsets aside.

In Orb's state with both rows on (`tools/orb-state.mjs`, 39 keys of 36 rows, 0 wrong):
- `rollback_check --setup=trial`: 120 comparisons, 0 failures. The trial line reads "plain fight true" and lists `down_grace` as Pile-On only.
- `desync_check --setup=trial`: 5 runs, 11 checkpoints matched.
- `plain_fight_check`: 0 failed.
- `horde_check --trial --only=t15,t16,t23,t35`: 67 checks, 0 failed.

## Files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `grant-tools-plain-grace.patch` | Tools | the two rows at the end of `tools/trial-switches.json` |
| `grant-netcode-plain-grace.patch` | Netcode | `net/tools/trial.gd`: plain_fight's arm and line; down_grace as Pile-On only, its arm and line |

Both apply on 0db371dba, today's main.
