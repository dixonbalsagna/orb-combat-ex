# HELD: the trial rows that turn the lens and the tips on in Orb's copy

Encounter, 17 December, on the EP's word. Ready to land after `lens-tips`, once these clear:
- Rendering's verdict that `inView` matches the picture;
- a look gate;
- both flash modes over a rest and a tipping wave, with these rows on.

| Patch | Owner | What |
| :--- | :--- | :--- |
| `grant-tools-trial-row.patch` | Tools | `tools/trial-switches.json`: two rows after `rest_swing`. `rest_lens` turns on `data/fight/horde.json` `rest.swing.lens.enabled`; `pile_on_tips` turns on `tip.enabled` |
| `grant-netcode.patch` | Netcode | `net/tools/trial.gd`: both ids among the Pile-On-only switches, their tool forces (`DirSwing.setLensForce`, `setTipForce`), and their words in the trial line |

Both apply on `lens-tips` on 4d8ddb22e.

## What I checked

- **Tools' trial-switch self-test:** passes, 17 checks.
- **`node tools/trial-switches.mjs --check`** on the tree in Orb's state: 25 rows fit, and Netcode's trial setup knows each.
- **`node tools/orb-state.mjs`:** sets and reads back 31 keys of 28 rows, 0 wrong. Both keys are true after it.

Netcode's rollback (Pile-On and trial setups) and desync runs on a main-data copy with both patches: (being run).

If the rear-third's held trial row lands first, both rows still go after it. They append at the same place, so one of the two will need re-cutting.
