#!/bin/bash
# render-old-opening re-run: the three edited checks on ro/n (the new opening + the pins), and the flight control (the pin taken out: the floor must fail); one Godot job, below-normal, a fresh data folder
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
O="$P/ro/out/n2"; mkdir -p "$O"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
cd "$P/ro/n" || exit 1
: > "$O/results.txt"
for n in cover_water_check lake_water_check flight_check flight_ctl; do s=$(date +%s); bash "$G" --headless --path . --script res://render/tools/$n.gd > "$O/$n.log" 2>&1; echo "$n exit $? ($(grep -c '^FAIL' "$O/$n.log") FAIL lines, $(( $(date +%s) - s )) s)" >> "$O/results.txt"; done
echo DONE >> "$O/results.txt"
