# calm-panes v3 candidate: Rendering's read (2026-12-15, 02:00 to 03:00)

Camera's `docs/camera/pending/calm-panes-v3-candidate/calm-panes.patch` (sha1 `832795933897`) with `docs/camera/pending/calm-panes/grant-rendering-main.patch`, on main `d54e9dd86` (calm-split landed and on, a0503ab47), in Orb's full state, against main itself. Both parting clips of `tools/flash/sources.json` (`pileon-scatter-night-2p` seed 3, `pileon-apart-night-2p` seed 1; 1,500 ticks; `planet=7&touch=3&sky=night`), web builds. The read of v2 is `docs/rendering/runs/44ad2ed10/calm-panes-v2/`.

**Verdict: v3 can go in with the split on.** The wander-off clip that v2 failed reads as main again, in both modes and at both sizes; nothing reads worse than main; the parting clip with Reduce flashing off, main's own fail, is a little better.

## Flash

The worse of full and half scale; PASS is 2.5 or less.

| Clip, look, size | main | + v3 | (v2, for comparison) |
| :--- | :--- | :--- | :--- |
| wander-off, default, 960x540 | 2.5 PASS | **2.5 PASS** | 3.5 FAIL |
| wander-off, Reduce flashing off, 960x540 | 2.5 PASS | **2.5 PASS** | 3.5 FAIL |
| wander-off, default, 1024x768 | 2.5 PASS | **2.5 PASS** | 2 PASS |
| wander-off, Reduce flashing off, 1024x768 | 2.5 (FAIL on another measure at half scale) | **2.5 PASS** | 3 FAIL |
| parting, default, 960x540 | 2 PASS | **2 PASS** | 2 PASS |
| parting, Reduce flashing off, 960x540 | 4 FAIL | 3.5 FAIL (half scale; 2.5 at full) | 3.5 FAIL |
| parting, default, 1024x768 | 2 PASS | **2 PASS** | 1.5 PASS |
| parting, Reduce flashing off, 1024x768 | 3 FAIL | 3 over the gate (full scale; 2.5 at half) | 3 FAIL |

Main's own parting clip now passes in the default look (calm-split, on main since a0503ab47); with Reduce flashing off it fails as before, and v3 lowers it.

## v3b (03:45, `calm-panes-v3b.patch`, sha1 `30c25cab3237`): read 04:20

The hold while the split opens is for the player's height only. Same base, same clips, Orb's full state; the worse of full and half scale.

| Clip, look, size | main | v3 | **v3b** |
| :--- | :--- | :--- | :--- |
| wander-off, default, 960x540 | 2.5 PASS | 2.5 PASS | **2.5 PASS** (the 15%-lower sensitivity run 3; v3 and main 2.5) |
| wander-off, Reduce flashing off, 960x540 | 2.5 PASS | 2.5 PASS | **2.5 PASS** |
| wander-off, default, 1024x768 | 2.5 PASS | 2.5 PASS | **2.5 PASS** |
| wander-off, Reduce flashing off, 1024x768 | 2.5 (FAIL on another measure) | 2.5 PASS | **2.5 PASS** |
| parting, default, 960x540 | 2 PASS | 2 PASS | **2.5 PASS** (at the limit) |
| parting, Reduce flashing off, 960x540 | 4 FAIL | 3.5 FAIL | 3.5 FAIL (half scale; 2.5 at full) |
| parting, default, 1024x768 | 2 PASS | 2 PASS | **2.5 PASS** (at the limit) |
| parting, Reduce flashing off, 1024x768 | 3 FAIL | 3 over the gate | 3 over the gate (full scale; 2.5 at half) |

Headless, 16 matches: as v3 (parting 0 ticks off; wander-off 3, all while the split opens, longest 3), with fewer opening jolts over half a width a second (326 against 363 parting, 97 against 113 wander-off) and the sharpest a little lower (3.23 and 4.35).

**v3b passes every reading main passes and fails only where main fails, no worse than main or v3 there.** It has less margin than v3 in the parting clip's default look (2.5, at the limit, where v3 reads 2) and in the wander-off clip's sensitivity run at 960x540 (3 against 2.5).

## Headless (`render/tools/two_player_read.gd`, v3 as it ships against its halves switched off)

| | parting, seeds 1 to 8 | wander-off, seeds 1 to 8 |
| :--- | :--- | :--- |
| ticks a player is drawn off the picture (one view, opening, open) | **0, 0, 0** (off: 0, 284, 50) | **0, 3, 0**, longest 3 (off: 3, 66, 51, longest 14) |
| sharpest jolt opening / open, widths a second | 3.28 / 1.44 (off: 6.73 / 4.81) | 4.48 / 2.59 (off: 6.04 / 7.12) |
| the camera's sum misses a drawn body by | 1 px at most | 1 px at most |

## pane_check

Rendering's `docs/rendering/pending/pane-check-drawn/pane-check.patch` (9aa514d39a27) applies to main + v3 + the grant unchanged: 71 of 71 in Orb's state (the two-player Pile-On pass taken as drawn) and on main's data, the drawn chest 0.000 px from the rig's place (v3 carries the depth change). On main's data with all three, the 15 render gates, feet_check and `pile_calm_check` (60) exit 0.

## Scratch

This session's scratchpad `c4/`: `MS` main in Orb's state, `MS3` + v3 + grant (+ pane-check for its run), `MM3` main's data + v3 + grant + pane-check (gates). Captures `c4/cap/v3-*`, readings `c4/out/ana.txt`.
