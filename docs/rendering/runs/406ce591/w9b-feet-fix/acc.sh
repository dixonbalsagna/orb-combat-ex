#!/bin/bash
# acc.sh: on w9b/t (land-w9b 406ce591f + the lift fix in render/core/tile_field.gd; run 1 had rules 1 and 2, in gates1/; run 2, rule 2 alone, in gates/): feet_check default, small split, big split, determinism (+ --intro),
# then the rest of the EP's render gate set; one Godot job at a time, below-normal, a fresh data folder.
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
cd "$P/w9b/t" || exit 1
O="$P/w9b/gates"; mkdir -p "$O"; : > "$O/results.txt"
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
run(){ n=$1; shift; s=$(date +%s); bash "$G" --headless --path . --script res://render/tools/$n.gd "$@" > "$O/$n$TAG.log" 2>&1; echo "$n$TAG exit $? ($(( $(date +%s) - s )) s) $(grep -E '[0-9]+ seeds:|HORDE DRAW|check (passed|FAILED)' "$O/$n$TAG.log" | tail -1 | cut -c1-150)" >> "$O/results.txt"; }
run feet_check; TAG=_small run feet_check -- --size=small --split; TAG=_big run feet_check -- --size=big --split; run determinism; TAG=_intro run determinism -- --intro --seeds=2 --ticks=900
echo "ACCEPTANCE DONE" >> "$O/results.txt"
run seam_sweep -- --size=1280x720; run ground_check; run flight_check; run flash_check; run pane_check; run lane_check; run drawn_check -- --tiles; run ground_link_check; run cue_check -- --profile=spaced; run patch_check; run shape_check; run sky_check; run flash_reg_check; run depth_check; run open_check; run after_check; run hud_words_check; run stage_check; run dev_keys_check; run horde_draw_check
(node tools/validate.js > "$O/validate.log" 2>&1; echo "validate exit $?" >> "$O/results.txt")
echo DONE >> "$O/results.txt"
