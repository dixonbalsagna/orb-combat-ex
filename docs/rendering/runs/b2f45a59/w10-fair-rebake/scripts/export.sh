#!/bin/bash
# export.sh <tree>: w10/<tree> with the scratch hook (hook.diff: page words bigplanet, slowfill (b2f45a591: Tools' plain scene is on main)) exported to w10/web/<tree>/site/play,
# then the hook taken off again. One Godot job, below-normal, fresh data. For the look-gate stills only.
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
t="$1"; T="$W/$t"; O="$W/out"; R="$O/results.txt"
cd "$T" || exit 1
git -c core.autocrlf=false apply "$W/hook.diff" && echo "$t hooked" >> "$R"
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
bash "$G" --headless --path . --import > "$O/exp-$t-import.log" 2>&1
mkdir -p "$W/web/$t/site/play"
s=$(date +%s); bash "$G" --headless --path . --export-release Web "$W/web/$t/site/play/index.html" > "$O/exp-$t.log" 2>&1; e=$?
echo "$t export exit $e ($(( $(date +%s) - s )) s; $(ls "$W/web/$t/site/play" | wc -l) files; tmpproject lines $(grep -c tmpproject "$O/exp-$t.log"))" >> "$R"
git -c core.autocrlf=false apply -R "$W/hook.diff" && echo "$t unhooked" >> "$R"
cmp -s render/tools/flash_capture.gd "$W/hk2/a/render/tools/flash_capture.gd" && echo "$t flash_capture back as main's" >> "$R"
