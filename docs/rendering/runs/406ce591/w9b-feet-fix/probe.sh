#!/bin/bash
# probe.sh <out tag> <args>: feet_probe9 on w9b/t (land-w9b 406ce591f + the probe); one Godot job, below-normal, a fresh data folder
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
T="$P/w9b/t"; O="$P/w9b/out"; mkdir -p "$O"; tag="$1"; shift
cd "$T" || exit 1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
[ -d .godot ] || bash "$G" --headless --path . --import > "$O/import.log" 2>&1
s=$(date +%s); bash "$G" --headless --path . --script res://render/tools/feet_probe9.gd -- "$@" > "$O/$tag.log" 2>&1
echo "$tag ($*) exit $? ($(( $(date +%s) - s )) s): $(grep -E '^(ok|FAIL)' "$O/$tag.log" | tail -1)" >> "$O/results.txt"
