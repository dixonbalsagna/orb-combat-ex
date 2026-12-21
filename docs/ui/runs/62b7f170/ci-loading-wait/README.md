# CI fix: the restart check waits for the loading screen

**Why CI is red.** `ui/tools/restart_check.gd --phase=save` fails "remap: Light on the keyboard is rebound" on main. The check starts the game, waits until `main.host.loading()` is false, then opens the Remap screen and presses Z. Since Rendering's stepped build (batch 2), the host is done loading while the HUD's loading screen (`_load_state = {phase: "match", progress: 1.0}`) is still up for a few frames. `UiHud._unhandled_input` sends every key to `_loading_input` while `is_loading()` is true (only Back is answered), so Z never reaches the Remap screen and the capture stays open. That failure also makes the save phase exit before its Quit step, which is the second line in CI.

**Fix.** One line in `ui/tools/restart_check_core.gd` (`_ready_game`): also wait for `not hud.is_loading()`. No game code changes.

**Checked.** In a scratch tree of main d5e1a42ab: reproduced the failure; with the patch `restart_check --phase=save` 4 checks, 0 failed, then `--phase=check` 7 checks, 0 failed (same data folder).

Same wait without the loading test, not in CI and not changed: `ui/tools/report_pad_walk.gd:78`.
