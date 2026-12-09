#!/bin/bash
# export.sh <tree>: ck/<tree> exported to ck/web/<tree>/site/play (one Godot job, below-normal, a fresh data folder, a time limit). The knobs are page words; no hook.
S="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/ck"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
t="$1"; T="$S/$t"; O="$S/out"; R="$O/results.txt"
cd "$T" || exit 1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
timeout 1200 bash "$G" --headless --path . --import > "$O/exp-$t-import.log" 2>&1; echo "$t import exit $?" >> "$R"
mkdir -p "$S/web/$t/site/play"
s=$(date +%s); timeout 1200 bash "$G" --headless --path . --export-release Web "$S/web/$t/site/play/index.html" > "$O/exp-$t.log" 2>&1; e=$?
echo "$t export exit $e ($(( $(date +%s) - s )) s; $(ls "$S/web/$t/site/play" | wc -l) files; tmpproject lines $(grep -c tmpproject "$O/exp-$t.log"); errors $(grep -ciE 'SCRIPT ERROR|SHADER ERROR|Parse Error' "$O/exp-$t.log"))" >> "$R"
