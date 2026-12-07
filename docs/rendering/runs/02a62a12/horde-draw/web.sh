#!/bin/bash
# web.sh: two Web exports of w9/t (s482 + horde-pool-64, plus the scratch page word horde=1 in flash_capture.gd), pool 24 then 64, into w9/web24 and w9/web64;
# fresh data folder, one Godot at a time, below-normal; the tree is put back to pool 64 at the end
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
T="$P/w9/t"; O="$P/w9/out"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
cd "$T" || exit 1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
bash "$G" --headless --path . --import > "$O/web-import.log" 2>&1
echo "import exit $?" >> "$O/web.txt"
for n in 24 64; do
  sed -i -E "s/^const HORDE_FALLEN_MAX: int = [0-9]+ /const HORDE_FALLEN_MAX: int = $n /" render/core/look.gd
  mkdir -p "$P/w9/web$n/site/play"
  s=$(date +%s); bash "$G" --headless --path . --export-release Web "$P/w9/web$n/site/play/index.html" > "$O/web$n-export.log" 2>&1
  echo "web$n export exit $? ($(( $(date +%s) - s )) s) $(ls "$P/w9/web$n/site/play" | wc -l) files" >> "$O/web.txt"
done
sed -i -E "s/^const HORDE_FALLEN_MAX: int = [0-9]+ /const HORDE_FALLEN_MAX: int = 64 /" render/core/look.gd
echo WEBDONE >> "$O/web.txt"
