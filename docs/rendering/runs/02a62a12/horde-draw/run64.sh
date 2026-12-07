#!/bin/bash
# horde_draw_check on w9/t = s482 with horde-draw 549a6693 in place of 734acaf8 (= s482 + horde-pool-64 2591be48); then controls with the
# scratch pool at 24 and 40; the tree is put back to 64 at the end. One Godot job at a time, below-normal, a fresh data folder per run.
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
T="$P/w9/t"; O="$P/w9/out"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
cd "$T" || exit 1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
bash "$G" --headless --path . --import > "$O/p64-import.log" 2>&1
for n in 64 24 40; do
  sed -i -E "s/^const HORDE_FALLEN_MAX: int = [0-9]+ /const HORDE_FALLEN_MAX: int = $n /" render/core/look.gd
  export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
  s=$(date +%s); bash "$G" --headless --path . --script res://render/tools/horde_draw_check.gd > "$O/p64-pool$n.log" 2>&1; e=$?
  echo "pool $n: exit $e ($(( $(date +%s) - s )) s)" >> "$O/p64.txt"
  grep -E "^(alone|two)|^FAIL|HORDE DRAW" "$O/p64-pool$n.log" | grep -v "picture-frames" >> "$O/p64.txt"
done
sed -i -E "s/^const HORDE_FALLEN_MAX: int = [0-9]+ /const HORDE_FALLEN_MAX: int = 64 /" render/core/look.gd
echo P64DONE >> "$O/p64.txt"
