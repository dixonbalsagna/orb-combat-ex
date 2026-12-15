# calm-panes, second version: Rendering's look gate (2026-12-14 to 15)

Camera's `docs/camera/pending/calm-panes/` (calm-panes.patch and grant-rendering-main.patch), on main `44ad2ed10`, in Orb's full state, read with and without Rendering's `calm-split` (both patches, the switch on; the EP is gating it). Web builds, both parting clips of `tools/flash/sources.json` (`pileon-apart-night-2p`, seed 1; `pileon-scatter-night-2p`, seed 3; 1,500 ticks, words `planet=7&touch=3&sky=night`), at 960x540 and 1024x768, with Reduce flashing on (the default look) and off, read at full and half scale.

**Verdict: HOLD, for one thing.** Calm-panes does what it says: in eight parting matches no player is ever drawn off the picture, where main loses them every time the split opens. With calm-split, the parting clip's default look goes from main's fail to a pass. **But the wander-off clip, which passes on main, fails with calm-panes (3.5 at 960x540, both modes): the split's opening swings each half to its player's side across the bright hillside.** Camera's to calm; the rest is ready.

## What the player sees

`docs/rendering/img/calm-panes-v2/` (git-ignored: fighters):
- `apart-main-panes-both.png`: the parting fight at ticks 525, 995 and 1470, when main loses them. Left main, middle calm-panes, right calm-panes with calm-split. **On main both players are off the picture, with only the edge arrows; with calm-panes each is in his own half.** At night calm-split's change (the hillside's tone while the split is open) barely shows.
- `loop-apart2/parting.gif` and three stills, ticks 950 to 1030: main left, calm-panes with calm-split right. Player two's half keeps him at its right edge, partly under his own row of buttons, a note for Camera and UI.

Headless, the same parting fights (`render/tools/two_player_read.gd`, seeds 1 to 8, calm-panes as parked and with its switch off): as it ships, nobody is off the picture at any tick, in one view, opening or open; the camera's sum misses a drawn body by 1 px at most; jolts as the split opens: 313 over 0.5, 7 over 2, the sharpest 3.24 (switch off: 360, 24, 6.73). Player one is under his own interface 9.9% of the time in his half (switch off: 48.8%). Main, seed 1: both players off the picture in spells of up to 25 ticks at 517, 985 and 1464; the camera's sum misses a drawn body by up to 102 px.

## Flash

The worst of full and half scale. PASS is 2.5 or less.

| Clip, look, size | main | + calm-panes | + calm-split and calm-panes |
| :--- | :--- | :--- | :--- |
| parting, default, 960x540 | 4 FAIL | 3.5 FAIL | **2 PASS** |
| parting, default, 1024x768 | 3 FAIL | 3 FAIL | **1.5 PASS** |
| parting, Reduce flashing off, 960x540 | 4 FAIL | 3.5 FAIL | 3.5 FAIL |
| parting, Reduce flashing off, 1024x768 | 3 FAIL | 3 FAIL | 3 FAIL |
| wander-off, default, 960x540 | 2.5 PASS | **3.5 FAIL** | **3.5 FAIL** |
| wander-off, default, 1024x768 | 2.5 PASS | 3 FAIL | 2 PASS |
| wander-off, Reduce flashing off, 960x540 | 2.5 PASS | **3.5 FAIL** | **3.5 FAIL** |
| wander-off, Reduce flashing off, 1024x768 | 2.5 (FAIL on another measure) | 3 FAIL | 3 FAIL |

- The parting clip's failing second (ticks 1252 to 1266) is the hillside's lit and shaded faces, which calm-split holds in the default look: with both, the default look passes at both sizes. With Reduce flashing off, calm-split doesn't act, and the clip fails as on main.
- **The wander-off clip:** its failing stretch is frames 82 to 144: four changes in the one view as the first brawl starts (82 to 106), then four as the split opens (127 to 144), brighter and darker in turn, 5 to 12% of the picture each. Main opens the split at the same tick (126 to 128, headless, every camera), and counts as many changes over the clip (12), but spread out. With calm-panes each half opens on its own player's side: player two's half swings onto the pale hillside, which then fills most of it (ticks 132 to 165), where main's half keeps the dark sky.
- **Whose it is, by Camera's own switches** (the same 300 ticks, 960x540, default look; a plain capture of those ticks reproduces the fail, 3.5 at frame 82): with `POC_PANES` off, 1.5 and 2.5 at half scale, worst at tick 64, as main; with `POC_CURVE` off, 1.5 and 2.5, worst at 64, as main. **Only the two together fail.** The held-camera retake can't say here: held from tick 16 (a second before the stretch) the players leave the held picture by ticks 28 and 50, so it reads 0.5 with nobody in it.

## For Camera

- The opening: each half's swing to its player's side, in 0.28 s (`POC_PANE_OPEN`), across bright ground, and only with the curve on as well (my guess, not measured: with the curve a player high up is placed further out, so his half swings further). A slower opening, or the half's swing held until it has opened, would be the first thing to try. Then read the wander-off clip at 960x540 in both modes, and the parting clip.
- Player two at the right edge under his buttons (the loop): his box against UI's column.
- `pane_check`: Rendering's change (docs/rendering/pending/pane-check-drawn/) lands with calm-panes, with a depth change in `SplitFrame.project` (the proposal beside it) or Camera's own.

## Scratch

Trees in this session's scratchpad `c4/`: `C` main in Orb's state, `K` + calm-panes and its grant, `KS` + calm-split (on) as well, `KM` main's data + calm-panes + the depth proposal (gates). Captures `c4/cap/lp-*`, readings `c4/out/ana.txt`.
