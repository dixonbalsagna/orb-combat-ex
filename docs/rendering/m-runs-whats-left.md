# What's left for the camera-motion (M) runs in reduced mode

Rendering, 2026-11-30, at the EP's ask: paper only, no runs. It draws on Tools' cause table (`docs/tools/flash-cause-table-2026-11-29.md`), the pan-side scope (`pan-side-scope.md`) and the trials since:
- Camera's split-open-ease and reduced-wide;
- calm-tones (held since 2026-11-14);
- night floor, cap-rise, near-sink and tone compression (records in `runs/1f401fbe`, `runs/e7303f5d` and `runs/b9aee1ad`).

## What the trials taught

The analyser counts a pixel's change only when it reaches 0.1 of luminance within the last 60 frames.

**Levers that failed.** Making a change smaller or slower within a second mostly moves where the analyser's runs split; it doesn't remove them:
- tone compression shrank every change by up to a third;
- near-sink spread a sink over six ticks;
- cap-rise slowed the near line's return.

Each of these helped one window and hurt another.

**What removes a count.** Three things do:
- the change goes entirely under 0.1 (aiR107's hill, 0.13 to 0.18, against the sky, 0.010, mostly did at 35% tone, which is the likely reason that window fell to 2);
- the back-and-forth stops;
- the change takes longer than about a second.

The levers below are ranked by how likely they are to do one of those three on the named windows.

## Ranked

1. **aiR107: the held line read every frame (cap-every). Owner: Rendering. Measured on 2026-11-30 and dropped (`runs/e7303f5d/cap-every.txt`): aiR107 still reads 4 in both modes, with the same events at the same ticks. The line still follows the hill as far; reading it every frame only changes when it moves, not how far. The next lever is the crater drawn opening over time.** aiR107 isn't mainly a pan: the camera accounts for 0.5 of its 4. The rest is the near hill changing shape after a crater. With the line read once and never again, the window read 1, not 4. If cap-every fails, the next lever is the crater drawn opening over time (Rendering's crater look, with World's and Simulation's timing).
2. **No camera shake under Reduce flashing. Owner: Camera, with Controls for the setting's words.** Today only reduced *motion* quarters the shake; Reduce flashing leaves it on (`split_view.gd`, `_shake`), and the friends' package locks Reduce flashing on, not reduced motion. Shake is the one M cause that really is back-and-forth over window grids and building edges. The cause table names it in signaturedummy (4722-4784, 4959-5015) and ai-104 (2927-3020). It changes the game's feel ("power has weight"), so it's Orb's call, put as a feel question.
3. **Night window grids held within 0.1 of their facade under Reduce flashing. Owner: Rendering (building shader); look gate and Orb.** It's static, so nothing it does can be counted. It's aimed at the one pattern a pan sweeps hardest: lit windows on dark facades (0.02 to 0.05). **Measured on 2026-11-30 (`runs/4b58ae42/window-grids.txt`):**
- Downtown's grids are already within the line, because of the contrast budget (`building.gdshader` 7b).
- The ones over it are dark panes on pale towers (a gap of about 0.27) and on village houses (about 0.15), and the few lit panes (0.26 to 0.64).
- Windows hold 25 to 45% of the changed pixels.

Holding them all within 0.1 can't be done without a visible change: punched windows go faint and lit windows go dull. It's narrower than calm-tones' facade haze, which read "close to fogged". It would hit rushcity's pans over the city, signaturedummy, and ai-104's shake window. It would not hit ai-104's 3481-3620 window, which is silhouettes against pale ground. The cost is a dimmer night city in the default look.
4. **A cap on pan and zoom rate when following a launched body, under Reduce flashing. Owner: Camera.** Not yet tried; it's separate from split-open-ease and reduced-wide. It targets rushcity's 574-603 and 804-864 and ai-104's 3481-3620 (zooms of 2 to 4% and pans of 64 to 72 px a tick). Slower pans turn less of a window per tick, so runs take longer to fill. But widening the frame didn't help, so expect a partial effect at best. The cost is that a launched body leads the frame more.
5. **calm-tones arm A, the mountainside bands only. Owner: Rendering, already parked.** Measured: signature reduced 3.5 to 3, a small look cost. It helps neither ai-104 nor rushcity.
6. **The pale dusk ground. Owner: World.** ai-104's ground would have to drop from about 0.28 to about 0.13: a surface-wide shift in every dusk city. Last resort.

**Not proposed.** Pan haze (`PAN_WHIP`) is too close to the fades Orb rejected. Changing how the analyser reads isn't ours to change.
