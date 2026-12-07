#!/bin/bash
# g15.sh <tree> <out>: Rendering's 15 checks (docs/rendering/README.md gates table) one at a time, a fresh data folder, this shell at below-normal priority (its Godot runs inherit it)
R="C:/Users/<user>/Documents/Claude Proj/Breakers-Like"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
G="$R/tools/godot-run.sh"
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
cd "$1" || exit 1
O="$2"; mkdir -p "$O"
bash "$G" --headless --path . --import > "$O/import.log" 2>&1
echo "import exit $?" > "$O/results.txt"
run(){ n=$1; shift; bash "$G" --headless --path . --script res://render/tools/$n.gd "$@" > "$O/$n.log" 2>&1; echo "$n exit $? ($(grep -c '^FAIL' "$O/$n.log") FAIL lines)" >> "$O/results.txt"; }
for c in after depth flash flash_reg flight ground hud_words lane open pane patch shape sky stage; do run ${c}_check; done
run cue_check -- --profile=spaced
echo DONE >> "$O/results.txt"
