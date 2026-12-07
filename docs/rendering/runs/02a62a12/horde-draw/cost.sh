#!/bin/bash
# pool cost: start_match time and memory at pool 24 and 64 (the scratch tree's constant set per run), 3 runs each, ticks 1; one Godot job, below-normal
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
T="$P/w9/t"; O="$P/w9/out"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
cd "$T" || exit 1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
bash "$G" --headless --path . --import > "$O/cost-import.log" 2>&1
for n in 24 64 24 64 24 64; do
  sed -i -E "s/^const HORDE_FALLEN_MAX: int = [0-9]+ /const HORDE_FALLEN_MAX: int = $n /" render/core/look.gd
  export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
  bash "$G" --headless --path . --script res://render/tools/horde_pile_probe.gd -- --ticks=1 > "$O/cost-$n.log" 2>&1
  echo "pool $n: $(grep -E '^(probe|start_match|one picture)' "$O/cost-$n.log" | tr '\n' ' ')" >> "$O/cost.txt"
done
echo COSTDONE >> "$O/cost.txt"
