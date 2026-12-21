# opening-up-gate: the early height take-up only for a climb (Camera, 2026-12-20)

For the friend copy's G4. It follows opening-height (c342d52a5) and opening-up-pace (5e00801ab).

## Why

opening-height had each half take up its own height early as a reduced split opens, for pile_calm's row "two, the opening" (a climbing player left at the one view's height). opening-up-pace then set that pace to 0.5 s, which brought the scatter clip back to a pass. But the early take-up made `pileon-apart-night-2p` (Reduce flashing on) fail at 1024 full scale on its area-15% reading, at every pace:

| On 0791cef54, Orb's state | apart, 1024 s1 |
| :--- | :--- |
| without opening-height | 2.5 (area 2.5) PASS |
| take-up at 0.28 / 0.4 / 0.5 s | area 3.5 FAIL at each |

## The change (`opening-up-gate.patch`, against 3e843acc5; applies, 0 CR)

- `render/camera/split_rig.gd` `_outputs`: the early height take-up applies by how far the half's own height stands from the one view's, `far` (of the screen height): none under `POC_PANE_UP_NEAR` 0.05, all from `POC_PANE_UP_FAR` 0.15, eased between.
  - A climb gets it.
  - A sideways parting keeps the opening's own pace (0.6 s), as before opening-height.
- `render/camera/camera_params.gd`: the two numbers.
- The change only runs with calm-panes, two players and Reduce flashing on, while a split opens.

## Readings (Orb's state, Reduce flashing on, full clips; 960 s1/s2, 1024 s1/s2)

| Clip | Main today (0.5 s, every half) | This park |
| :--- | :--- | :--- |
| pileon-scatter-night-2p | 2.5/2.5, 2/2 (area 3) PASS | 2.5/2.5, 2/2 (area 3) PASS |
| pileon-apart-night-2p | 2/2, 2 (area 3.5) FAIL / 2.5 | 2.5/2, 2.5/2.5 (area 2.5) PASS |

- pileon-flight-1p has one player and no split, so it's unchanged (it passes).
- With Reduce flashing off nothing changes: the line is gated on it.

## Checks

- pile_calm_check `--two`, main's state: "two, the opening" 0.17 of the height (at most 0.20), the same as main.
- pile_calm_check, Orb's state: 84/84.
- pile_calm_check, main's state: see `results.txt`.

## The look gate

The picture only changes while a reduced split opens with the players parting sideways: each half's height then eases in at the opening's own pace, as it did before 12-20's CI fix (the side-by-side of reduced-calm-open, which landed, shows that look). In a climb it's main's look exactly. No new stills.
