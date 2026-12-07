#!/bin/bash
# the pool at 24 (the EP): the final park check, the web build, the switch-on captures against the pool at 12, the flash reading; one at a time, below-normal priority
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
R="C:/Users/<user>/Documents/Claude Proj/Breakers-Like"
G="$R/tools/godot-run.sh"
H="$P/h2"; O="$H/out"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
cd "$H/park" || exit 1
bash "$G" --headless --path . --script res://render/tools/horde_draw_check.gd > "$O/park-horde_draw_check-24.log" 2>&1; echo "park horde_draw_check 24 exit $?" >> "$O/results.txt"
bash "$H/build.sh" webq >> "$O/results.txt" 2>&1
bash "$H/cw.sh" webq on-q-r 0 600 "&horde=1" >> "$H/cap/list.txt"
bash "$H/cw.sh" webq on-q-n 0 600 "&horde=1" normal >> "$H/cap/list.txt"
cd "$R" || exit 1
MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL="*" node tools/flash/run-pixels.mjs --dir "$H/webq/build/site" --path "/play/index.html?flashcap=1&horde=1" --out "$H/pxq" --only mash --jobs 1 --sizes 960x540,1024x768 --all-readings > "$H/pxq.log" 2>&1; echo "flash 24 exit $?" >> "$O/results.txt"
echo DONE4 >> "$O/results.txt"
