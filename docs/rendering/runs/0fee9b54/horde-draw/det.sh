#!/bin/bash
# det.sh <tree> <out>: render/tools/determinism.gd plain and --intro, a fresh data folder, below-normal priority
R="C:/Users/<user>/Documents/Claude Proj/Breakers-Like"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
G="$R/tools/godot-run.sh"
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
cd "$1" || exit 1
mkdir -p "$2"
bash "$G" --headless --path . --import > "$2/import.log" 2>&1
bash "$G" --headless --path . --script res://render/tools/determinism.gd > "$2/determinism.log" 2>&1; echo "determinism exit $?" > "$2/results.txt"
bash "$G" --headless --path . --script res://render/tools/determinism.gd -- --intro --seeds=2 --ticks=900 > "$2/determinism_intro.log" 2>&1; echo "determinism_intro exit $?" >> "$2/results.txt"
