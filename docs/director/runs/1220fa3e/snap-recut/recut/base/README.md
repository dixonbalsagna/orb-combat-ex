# The re-cut's base checks (2026-12-02)

- `chk6`: snap_rules_check on the final tree (06b955a2): 57 ok, 0 failed.
- `bt_base`, `bt_beamseg`: beam_trial_check `--ci` on main + beamseg-trial + the well (no snap), and on main 3b9e9ecd + beamseg-trial alone. Both fail the same row ("... and dashing out the tick he can act he takes only the ticks before it (2, 14.6)"). Main alone passed it on 05df7d02, and no code has changed on main since.
- `ls_wl0`, `ls_bs0`, `ls_m0`: load_split on main + beamseg-trial + the well, on main + beamseg-trial, and on main 86b2326c alone. Only main alone is ok. beamseg-trial's `SimBeamSeg.defaultOn()` (sim/core) calls `DirBeamSpace.on()` by name.
