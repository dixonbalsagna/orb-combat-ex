#!/bin/bash
# feet probe on ro/n (scratch only): seed 8 at big, split, each bad sample printed; one Godot job, below-normal, a fresh data folder
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
cd "$P/ro/n" || exit 1
bash "$G" --headless --path . --script res://render/tools/feet_probe.gd -- --seeds=8,10 --size=big --split > "$P/ro/out/probe8.log" 2>&1; echo "probe exit $?"
