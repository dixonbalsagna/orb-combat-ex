# reduced-calm-open: with Reduce flashing on, a Pile-On split opens over 0.6 s (Camera, 2026-12-20)

For Legal's checklist G4 (the friend copy; Tools' docs/tools/friend-copy-plan.md). Internal.

## The change

- `render/camera/camera_params.gd`: new `POC_PANE_OPEN_REDUCED = 0.6` (s).
- `render/camera/split_rig.gd` `_update_layout`: with calm-panes and two players in a Pile-On, under Reduce flashing every split opening takes `POC_PANE_OPEN_REDUCED` at one speed. Before, an opening for a player on his way out took `POC_PANE_OPEN` (0.28 s).
- Reduce flashing off is unchanged: the code path is gated on `flash_reduced`. Outside a two-player Pile-On with pile-calm on (Orb's state) nothing runs, so main's state is unchanged too.
- Patch: `reduced-calm-open.patch`, against cf0fbb346 (applies; the two camera files are unchanged since f0c230c2f). No data, schema or test change.

## Why

On d8ced8943 in Orb's state, `pileon-scatter-night-2p` read 4 at 960 (FAIL) in both modes. The failing second (ticks 63 to 150) goes like this:
- one player dashes off at about 7,000 units a second;
- the split opens at once in 0.28 s (ticks 90 to 106);
- the two cross, and each half reverses and pans at 2 to 2.5 widths a second over the bright hill against the night sky.

The flips at ticks 89 to 106 are the hurried opening.

Ruled out, each by a read:
- Rendering's five new ground looks (`ground_depth`, `place_mask`, `ground_scars`, `ground_cracks`, `streets_laid`) all off: 4 to 3, still over the gate.
- The height tilt: it stays 0 here.
- The calm sweep: it doesn't bind here.
- Pane pace and haste at 1.0: still 4.
- The travel budget: 2.5, area 3.5 FAIL, and it loses a player for up to 36 ticks.
- A smaller fastest size (0.035), with or without a 0.7 sweep: still 4.

The opening time was screened on 300 ticks of the clip, with a scratch page word:

| Opening | 960 | 1024 |
| :--- | :--- | :--- |
| 0.28 s (main) | 4 | 2.5 |
| 0.45 s | 2 / 2 | 2.5 / 3 (over the gate) |
| 0.6 s | 2.5 / 2.5 | 2 / 2 |

## Readability (render/tools/two_player_read.gd scenes, a scratch probe, 8 seeds × 1920 ticks, Reduce flashing on)

| Scene | Off a picture (one view / opening / open) | Opening jolts over 0.5, 1, 2 widths/s per tick |
| :--- | :--- | :--- |
| scatter, main | 6 / 0 / 0 | 59, 7, 2 |
| scatter, 0.6 s | 6 / 0 / 0 | 21, 4, 2 |
| apart, main | 0 / 0 / 0 | 302, 50, 5 |
| apart, 0.6 s | 0 / 0 / 0 | 206, 42, 5 |

Players are drawn at the same sizes. The opening's no-lag hold (`POC_PANE_OPEN_HOLD`) keeps each player in his half throughout.

## Records

See `results.txt` for the full clip readings in both modes and the checks.
