#!/bin/bash
# horde_draw_check attribution on a copy of the EP's s482 (scratch only): the fallen pool raised to 64 so each run shows its true peak in view.
# Runs, one Godot job at a time, below-normal priority, a fresh data folder each: 1 as gated; 2 Camera's horde-camera reversed; 3 the old opening (planet.json touchClear 0), Camera back on.
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
T="$P/w9/t"; O="$P/w9/out"; mkdir -p "$O"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
: > "$O/results.txt"
sed -i 's/^const HORDE_FALLEN_MAX: int = 24 /const HORDE_FALLEN_MAX: int = 64 /' "$T/render/core/look.gd"; grep -c "HORDE_FALLEN_MAX: int = 64" "$T/render/core/look.gd" >> "$O/results.txt"
run(){ ( export ORB_RUN_DATA="$(bash "$G" --fresh --where)"; cd "$T" && bash "$G" --headless --path . --import > "$O/$1-import.log" 2>&1; s=$(date +%s); bash "$G" --headless --path . --script res://render/tools/horde_draw_check.gd > "$O/$1.log" 2>&1; echo "$1 exit $? ($(( $(date +%s) - s )) s)" >> "$O/results.txt"; grep -E "^(alone|two)" "$O/$1.log" | grep -v "picture-frames" >> "$O/results.txt" ); }
run a-gated
(cd "$T" && git -c core.autocrlf=false apply -R "$P/w9/horde-camera.patch") && echo "camera reversed" >> "$O/results.txt"
run b-nocamera
(cd "$T" && git -c core.autocrlf=false apply "$P/w9/horde-camera.patch") && echo "camera back" >> "$O/results.txt"
sed -i 's/"touchClear": 4876\.0,/"touchClear": 0.0,/' "$T/data/biomes/planet.json"; grep -c '"touchClear": 0.0' "$T/data/biomes/planet.json" >> "$O/results.txt"
run c-oldopening
echo DONE >> "$O/results.txt"
