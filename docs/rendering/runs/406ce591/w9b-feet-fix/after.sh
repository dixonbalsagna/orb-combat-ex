#!/bin/bash
# after.sh (after acc.sh): on w9b/t, one Godot at a time, below-normal, fresh data: water_tile_check --verbose (with the fix); determinism (+ --intro) with the
# base tile_field.gd (to compare the finals); then web exports with hook.diff (scene plainai), base and fix, into w9b/web/{base,fix}; the tree is put back (fix, no hook).
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
until grep -q "^DONE" "$P/w9b/gates/results.txt" 2>/dev/null; do sleep 20; done
T="$P/w9b/t"; O="$P/w9b/gates"; cd "$T" || exit 1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
s=$(date +%s); bash "$G" --headless --path . --script res://render/anim/tools/water_tile_check.gd -- --verbose > "$O/water_tile_fix.log" 2>&1; echo "water_tile_check (fix) exit $? ($(( $(date +%s) - s )) s)" >> "$O/after.txt"
cp "$P/w9b/base/tile_field.gd" render/core/tile_field.gd
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
bash "$G" --headless --path . --script res://render/anim/tools/water_tile_check.gd -- --verbose > "$O/water_tile_base.log" 2>&1; echo "water_tile_check (base) exit $?" >> "$O/after.txt"
bash "$G" --headless --path . --script res://render/tools/determinism.gd > "$O/determinism_base.log" 2>&1; echo "determinism (base) exit $?" >> "$O/after.txt"
bash "$G" --headless --path . --script res://render/tools/determinism.gd -- --intro --seeds=2 --ticks=900 > "$O/determinism_intro_base.log" 2>&1; echo "determinism intro (base) exit $?" >> "$O/after.txt"
git -c core.autocrlf=false apply "$P/bl/hook.diff" && echo "hooked" >> "$O/after.txt"
for v in base fix; do
  [ "$v" = fix ] && cp "$P/w9b/fix_tile_field.gd" render/core/tile_field.gd
  mkdir -p "$P/w9b/web/$v/site/play"
  bash "$G" --headless --path . --export-release Web "$P/w9b/web/$v/site/play/index.html" > "$O/export-$v.log" 2>&1; echo "export $v exit $? ($(ls "$P/w9b/web/$v/site/play" | wc -l) files; tmpproject $(grep -c tmpproject "$O/export-$v.log"))" >> "$O/after.txt"
done
git -c core.autocrlf=false apply -R "$P/bl/hook.diff" && echo "unhooked" >> "$O/after.txt"
cmp -s render/core/tile_field.gd "$P/w9b/fix_tile_field.gd" && echo "tree back on the fix" >> "$O/after.txt"
echo AFTERDONE >> "$O/after.txt"
