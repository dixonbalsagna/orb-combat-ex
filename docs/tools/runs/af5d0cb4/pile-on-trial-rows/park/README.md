# Trial rows: far_flat_out and entry_ease (one park)

Tools, 2026-12-15. EP's brief: Orb's copy takes both of Encounter's Pile-On follow-ups. **This park replaces `../far-flat-out-row/`** (the first row alone); apply this one, not that one.

## What it does

Two rows in `tools/trial-switches.json`, so `node tools/desktop-local-build.mjs --trial` turns them on in Orb's copy. Main keeps both off, so a testers' package is unchanged.

| Row | What Orb reads | Key | Main | Orb's copy |
| :-- | :-- | :-- | :-- | :-- |
| `far_flat_out` | Pile-On's pack keeps up when you fly off flat out: bodies more than 8 body heights away fly flat out back to you; closer in they circle at their own pace, as they do now. | `play.farFlatOut` | false | true |
| `entry_ease` | Pile-On's new enemies slow to a stop over their last few metres instead of arriving at full speed. | `play.entryEaseTicks` | 0 | 8 |

| Patch | sha1 (12) | Files | Owner |
| :-- | :-- | :-- | :-- |
| `trial-rows.patch` | `8d78537e9b1f` | `tools/trial-switches.json` (two rows) | Tools |

## Apply order (on `04cfa6272`)

1. Game Design's `circling.patch`, `arrival.patch` (`docs/design/pending/pile-on-speed/`).
2. far-flat-out: `grant-horde-data.patch`, `grant-tools.patch`, `far-flat-out.patch`.
3. entry-ease: `grant-horde-data.patch`, `grant-tools.patch`, `entry-ease.patch`.
4. `git -c core.autocrlf=false apply docs/tools/pending/pile-on-trial-rows/trial-rows.patch`.
5. **Netcode's lines** in `net/tools/trial.gd` (not mine): `far_flat_out` and `entry_ease` must be known, or `--check` fails ("net/tools/trial.gd does not know it") for both. Both act only in a Pile-On match (DirHorde), so the smallest fix is both ids in `PILE_ON_ONLY`; whether the Pile-On net rows should also drive them (as `fall_flight` does) is Netcode's call. Land it in the same push as the rows.

## Checks (scratch clone: all eight patches then mine, on `04cfa6272`)

- All eight apply in that order, then the rows patch.
- `trial-switches --check`: fails only on the two Netcode lines above; with both ids tried in `PILE_ON_ONLY`: "22 row(s) fit this tree and Netcode's trial setup knows each". Self-test 17 ok.
- `orb-state` puts the tree in Orb's full state: **28 keys of 25 rows, 0 wrong**, read back; `data/fight/horde.json` then reads `farFlatOut` true and `entryEaseTicks` 8. Its self-test ok (11 checks; run on a tree not yet put in the state, as it expects).
- Full validate 355 files, 0 errors; validator self-test 10583 of 10583; 0 CRLF in the patch.
- Not run: Godot (not needed for the rows); a trial build's read-back happens at export. Encounter's `horde_check` in Orb's state (293 of 293) covers the behaviour.

## Risks

- `entry_ease` is the first trial row whose value is a number (0 to 8), not a switch; `orb-state` and the trial-switches check handle it (read back as 8).
- The ordering above matters: the rows need both keys in the data.
