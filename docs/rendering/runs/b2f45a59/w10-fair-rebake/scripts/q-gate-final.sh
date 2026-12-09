#!/bin/bash
# the EP's render gate set (docs/ep/gate/render-gates.sh's list) on w10/fix, one job at a time, below-normal, each under a limit, a fresh data folder each;
# plus feet_check --slow (default and big), and render determinism on w10/base for the finals (golden-neutral)
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
R="$W/out/results.txt"
echo "== q-gate $(date '+%a %H:%M') fix tree = b2f45a591 + w10-fair-rebake.patch" >> "$R"
g(){ TL=900 bash "$W/run.sh" fix "g-$1" "${@:2}"; }
g seam_sweep seam_sweep -- --size=1280x720
g ground_check ground_check
g flight_check flight_check
g flash_check flash_check
g pane_check pane_check
g lane_check lane_check
g drawn_check drawn_check -- --tiles
g ground_link_check ground_link_check
g feet_check feet_check
g feet_check_small feet_check -- --size=small --split
g feet_check_big feet_check -- --size=big --split
g feet_check_slow feet_check -- --slow
g feet_check_big_slow feet_check -- --size=big --split --slow
g feet_check_small_slow feet_check -- --size=small --split --slow
g determinism determinism
g determinism_intro determinism -- --intro --seeds=2 --ticks=900
g cue_check cue_check -- --profile=spaced
g patch_check patch_check
g shape_check shape_check
g sky_check sky_check
g flash_reg_check flash_reg_check
g depth_check depth_check
g open_check open_check
g after_check after_check
g hud_words_check hud_words_check
g stage_check stage_check
g dev_keys_check dev_keys_check
g horde_draw_check horde_draw_check
TL=900 bash "$W/run.sh" base g-base-determinism determinism
TL=900 bash "$W/run.sh" base g-base-determinism_intro determinism -- --intro --seeds=2 --ticks=900
(cd "$W/fix" && node tools/validate.js > "$W/out/g-validate.log" 2>&1; echo "g-validate exit $?" >> "$R")
echo "QGATEDONE $(date '+%H:%M')" >> "$R"
