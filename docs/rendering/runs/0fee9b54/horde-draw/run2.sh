#!/bin/bash
# after run1: the pool-24 measure (scratch only), one Godot job, below-normal priority, a fresh data folder
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
R="C:/Users/<user>/Documents/Claude Proj/Breakers-Like"
G="$R/tools/godot-run.sh"
O="$P/h2/out"
until grep -q DONE1 "$O/results.txt" 2>/dev/null; do sleep 10; done
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
cd "$P/h2/p24" || exit 1
bash "$G" --headless --path . --import > "$O/p24-import.log" 2>&1; echo "p24 import exit $?" >> "$O/results.txt"
bash "$G" --headless --path . --script res://render/tools/horde_draw_check.gd > "$O/p24-horde_draw_check.log" 2>&1; echo "p24 horde_draw_check exit $?" >> "$O/results.txt"
echo DONE2 >> "$O/results.txt"
