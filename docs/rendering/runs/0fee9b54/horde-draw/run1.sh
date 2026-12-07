#!/bin/bash
# horde-draw re-cut on horde-strikes: one Godot job at a time, below-normal priority, a fresh data folder per tree
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
R="C:/Users/<user>/Documents/Claude Proj/Breakers-Like"
G="$R/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
O="$P/h2/out"; mkdir -p "$O"
chk(){ t=$1; export ORB_RUN_DATA="$(bash "$G" --fresh --where)"; cd "$P/h2/$t" || return; bash "$G" --headless --path . --import > "$O/$t-import.log" 2>&1; echo "$t import exit $?" >> "$O/results.txt"; bash "$G" --headless --path . --script res://render/tools/horde_draw_check.gd > "$O/$t-horde_draw_check.log" 2>&1; echo "$t horde_draw_check exit $?" >> "$O/results.txt"; }
chk park
chk old
bash "$P/ad/g15.sh" "$P/h2/park" "$O/park-g15"
echo "park g15 done" >> "$O/results.txt"
bash "$P/h6/det.sh" "$P/h2/park" "$O/park-det"
bash "$P/h6/det.sh" "$P/h2/base" "$O/base-det"
echo "det done" >> "$O/results.txt"
bash "$P/h2/build.sh" webb >> "$O/results.txt" 2>&1
bash "$P/h2/build.sh" webo >> "$O/results.txt" 2>&1
bash "$P/h2/build.sh" webp >> "$O/results.txt" 2>&1
echo DONE1 >> "$O/results.txt"
