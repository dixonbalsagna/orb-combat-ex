#!/bin/bash
# bootprobe.sh: boot_entry.gd's load time (3 fresh processes each) and the warm-up's drawn list (tile ground and look on/off), on bl/bb (base) then bl/park (fix); one Godot job, below-normal, fresh data
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
O="$P/bl/out"; R="$O/boot.txt"; : > "$R"
for t in bb park; do
  cd "$P/bl/$t" || exit 1
  export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
  bash "$G" --headless --path . --import > "$O/boot-$t-import.log" 2>&1; echo "$t import exit $?" >> "$R"
  for r in 1 2 3; do
    export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
    bash "$G" --headless --path . --script res://render/tools/warm_probe.gd -- --load-only > "$O/boot-$t-load$r.log" 2>&1
    echo "$t load $r: $(grep -E '^(load|then)' "$O/boot-$t-load$r.log" | tr '\n' ' ')" >> "$R"
  done
  export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
  bash "$G" --headless --path . --script res://render/tools/warm_probe.gd > "$O/boot-$t-list.log" 2>&1
  echo "$t list exit $?" >> "$R"; grep -E "^tile ground|SCRIPT|ERROR.*res:" "$O/boot-$t-list.log" >> "$R"
done
echo BOOTDONE >> "$R"
