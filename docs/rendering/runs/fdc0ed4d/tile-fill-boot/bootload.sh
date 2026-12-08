#!/bin/bash
# bootload.sh: boot_load_probe (boot_entry.gd's load, then its STEPS one by one, then main.tscn) in 3 fresh processes each on bl/bb (base) and bl/park (fix), alternating; one Godot job, below-normal
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
O="$P/bl/out"; R="$O/bootload.txt"; : > "$R"
for r in 1 2 3; do
  for t in bb park; do
    cd "$P/bl/$t" || exit 1
    export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
    bash "$G" --headless --path . --script res://render/tools/boot_load_probe.gd > "$O/bootload-$t-$r.log" 2>&1
    echo "$t run $r: $(grep -E '^(boot_entry|the longest)' "$O/bootload-$t-$r.log" | tr '\n' ' ')" >> "$R"
  done
done
echo BLDONE >> "$R"
