#!/bin/bash
# horde pile probe on w9/t (scratch: s482 copy + Camera's park already in s482, pool 256, the shipped opening); one Godot job at a time, below-normal, a fresh data folder each run
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
T="$P/w9/t"; O="$P/w9/out"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
cd "$T" || exit 1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
bash "$G" --headless --path . --import > "$O/pile-import.log" 2>&1
for v in "$@"; do
  name="pile-${v//[^a-z0-9]/}"; [ -z "${v}" ] && name=pile-plain
  export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
  s=$(date +%s); bash "$G" --headless --path . --script res://render/tools/horde_pile_probe.gd -- $v > "$O/$name.log" 2>&1
  echo "$name exit $? ($(( $(date +%s) - s )) s)" >> "$O/pile.txt"
done
echo PILEDONE >> "$O/pile.txt"
