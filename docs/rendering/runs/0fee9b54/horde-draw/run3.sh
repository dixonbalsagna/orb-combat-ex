#!/bin/bash
# after the captures: the final park check (the stolen row a note), one Godot job, below-normal priority, a fresh data folder
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
R="C:/Users/<user>/Documents/Claude Proj/Breakers-Like"
G="$R/tools/godot-run.sh"
O="$P/h2/out"
until grep -q "CAPS DONE" "$P/h2/cap/list.txt" 2>/dev/null; do sleep 10; done
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
cd "$P/h2/park" || exit 1
bash "$G" --headless --path . --script res://render/tools/horde_draw_check.gd > "$O/park-horde_draw_check-final.log" 2>&1; echo "park horde_draw_check final exit $?" >> "$O/results.txt"
echo DONE3 >> "$O/results.txt"
