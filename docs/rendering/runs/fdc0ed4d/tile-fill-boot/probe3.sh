#!/bin/bash
# probe (scratch only): feet_probe3 (feet_check on the work clock, with each over sample's tiles printed) on bl/<tree>, seeds and size as given; one Godot job, below-normal, fresh data
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
T="$P/bl/$1"; out="$P/bl/out/$2"; shift 2; mkdir -p "$P/bl/out"
cd "$T" || exit 1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
bash "$G" --headless --path . --import > "$out-import.log" 2>&1
s=$(date +%s); bash "$G" --headless --path . --script res://render/tools/feet_probe3.gd -- "$@" > "$out.log" 2>&1
echo "$(basename "$out") exit $? ($(( $(date +%s) - s )) s): $(grep -E '^(ok|FAIL)' "$out.log" | tr '\n' '|')" >> "$P/bl/out/results.txt"
