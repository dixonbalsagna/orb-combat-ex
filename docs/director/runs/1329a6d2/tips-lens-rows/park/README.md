# The tips' and the lens's trial rows, as one park: tips, then lens

Encounter, 18 December. The EP's ask, after Rendering's swing-line landed and went on in Orb's state (14f1264bc), and crater_still passed in Orb's state with the tips on.

## The rows

Both rows go at the end of `tools/trial-switches.json`, after Camera's `layout_calm_normal` (d1b6d0da8), the tips first, then the lens.

- **`pile_on_tips`** (`data/fight/horde.json` `tip.enabled`): "In Pile-On a heavy blow that knocks an enemy out turns the course a few degrees, easing in, toward a town or city behind the fight you haven't seen yet, or a building just off the course, at most once every 3 seconds. A building turn waits until the knocked body lands. With none in reach the course doesn't turn."
- **`rest_lens`** (`rest.swing.lens.enabled`): "In Pile-On on medium and larger planets, the turn between waves brings a town, a skyline or a mountain into view behind the fight, one you haven't seen yet where there is one. On the small planet it's off."

`net/tools/trial.gd`:
- `pile_on_tips` and `rest_lens` are Pile-On only.
- `pile_on_tips`'s arm is the tips' tool force, as before.
- **`rest_lens`'s arm now sets the data's switch,** as `rear_third`'s does (`_held`, then `_hordeHash`), instead of the tool's force. A force stands over `lens.minPlanet`'s gate, so the trial's checks would have run the lens on the small planet, where Orb's copy has it off.
- The trial line adds "tips" and "rest lens".

## Order

- **[lens-medium](../lens-medium/) must land first.** Without its gate, the lens row turns the lens on on every planet, the small one included.
- **The rows replace** the older cuts in [tips-ready/trial-row](../tips-ready/trial-row/) and [trial-split](../trial-split/). Those don't apply on 14f1264bc: Netcode's clashed with swing-line's comment block.
- **The down warning's row, then plain_fight's,** go at the list's end after these, re-cut once these land.

## Checks

Orb's state as it would be: 14f1264bc with lens-medium and these rows (`tools/orb-state.mjs`, 35 keys of 32 rows; the tips on, the lens on with `minPlanet` medium, Rendering's swing-line on). One Godot job, below-normal priority.

| Check | Result |
| :--- | :--- |
| `horde_check --trial`, the whole | 393 checks, 0 failed |
| `rollback_check --setup=trial` | 120 comparisons, 0 failures. The trial line lists `pile_on_tips` and `rest_lens` as Pile-On only |
| `desync_check --setup=trial` | 5 runs, 11 checkpoints matched |
| `determinism.gd` | passes |
| CI's data job | 41 steps, 0 failed, on 14f1264bc with lens-medium and the rows; again on 5c543aa61 with the rows re-cut after `layout_calm_normal` |

Rendering's crater_still with the tips on passed in Orb's state (the EP, 18 December).

## Files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `grant-tools-tips-lens.patch` | Tools | the two rows at the end of `tools/trial-switches.json` |
| `grant-netcode-tips-lens.patch` | Netcode | `net/tools/trial.gd`: Pile-On only, the two arms, the trial line |

Both apply on 5c543aa61, today's main. The rows' gates ran on 14f1264bc: since then only Camera's row and its NOT_SIM entry have landed in these two files.
