#!/bin/bash
# horde_draw_check run c on w9/t (scratch: pool 64, Camera's park on, planet.json touchClear 0 = the old opening); one Godot job, below-normal, a fresh data folder
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
T="$P/w9/t"; O="$P/w9/out"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
cd "$T" || exit 1
bash "$G" --headless --path . --import > "$O/c-oldopening-import.log" 2>&1
s=$(date +%s); bash "$G" --headless --path . --script res://render/tools/horde_draw_check.gd > "$O/c-oldopening.log" 2>&1; echo "c-oldopening exit $? ($(( $(date +%s) - s )) s)" >> "$O/results.txt"
grep -E "^(alone|two)" "$O/c-oldopening.log" | grep -v "picture-frames" >> "$O/results.txt"
echo CDONE >> "$O/results.txt"
