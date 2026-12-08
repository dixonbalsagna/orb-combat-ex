#!/bin/bash
# gates.sh: the EP's render gate set (docs/ep/gate/render-gates.sh's list) on bl/park (fdc0ed4dc + tile-fill + boot-by-path), in two lanes instead of four;
# lane B then runs feet_check x3 on bl/bb (fdc0ed4dc + the steady-clock feet_check alone) for the base readings. Each lane its own fresh data folder, below-normal.
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
O="$P/bl/gates"; mkdir -p "$O"; : > "$O/results.txt"
cd "$P/bl/park" || exit 1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
bash "$G" --headless --path . --import > "$O/import.log" 2>&1; echo "import exit $?" >> "$O/results.txt"
run(){ n=$1; shift; s=$(date +%s); bash "$G" --headless --path . --script res://render/tools/$n.gd "$@" > "$O/$n$TAG.log" 2>&1; echo "$PFX$n$TAG exit $? ($(( $(date +%s) - s )) s)" >> "$O/results.txt"; }
( export ORB_RUN_DATA="$(bash "$G" --fresh --where)"; run feet_check; TAG=_small run feet_check -- --size=small --split; TAG=_big run feet_check -- --size=big --split; run determinism; TAG=_intro run determinism -- --intro --seeds=2 --ticks=900; echo "LANE A DONE" >> "$O/results.txt" ) &
( export ORB_RUN_DATA="$(bash "$G" --fresh --where)"; run seam_sweep -- --size=1280x720; run ground_check; run flight_check; run flash_check; run pane_check; run lane_check; run drawn_check -- --tiles; run ground_link_check; run cue_check -- --profile=spaced; run patch_check; run shape_check; run sky_check; run flash_reg_check; run depth_check; run open_check; run after_check; run hud_words_check; run stage_check; run dev_keys_check; run horde_draw_check
  (node tools/validate.js > "$O/validate.log" 2>&1; echo "validate exit $?" >> "$O/results.txt")
  cd "$P/bl/bb" || exit 1; export ORB_RUN_DATA="$(bash "$G" --fresh --where)"; O2="$O/base"; mkdir -p "$O2"
  for v in "" "_small" "_big"; do a=(); [ "$v" = _small ] && a=(-- --size=small --split); [ "$v" = _big ] && a=(-- --size=big --split); s=$(date +%s); bash "$G" --headless --path . --script res://render/tools/feet_check.gd "${a[@]}" > "$O2/feet_check$v.log" 2>&1; echo "BASE feet_check$v exit $? ($(( $(date +%s) - s )) s)" >> "$O/results.txt"; done
  echo "LANE B DONE" >> "$O/results.txt" ) &
wait
echo DONE >> "$O/results.txt"
