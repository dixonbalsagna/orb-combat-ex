#!/bin/bash
# A2 job 1: chase_rush_check on e3050aa0, trial switches off (c0) and all on (c1). One Godot at a time, below normal.
SP="${SP:?}"
R="${R:?}"
GR="$R/tools/godot-run.sh"
cd "$SP" || exit 1
rm -rf "${SP:?}/c0" "${SP:?}/c1"
mkdir -p c0 c1
git -C "$R" archive e3050aa0 | tar -x -C c0
git -C "$R" archive e3050aa0 | tar -x -C c1
cat > flip_all.mjs <<'JS'
import { applyRows, choose, readList } from 'file:///${R:?}/tools/trial-switches.mjs';
const root = process.argv[2];
for (const l of applyRows(root, choose(readList(root).rows, 'all'))) console.log(l);
JS
node flip_all.mjs "$SP/c1" > chase_switches.txt 2>&1 || { echo "flip failed"; cat chase_switches.txt; exit 1; }
export ORB_RUN_DATA="$SP/ord_chase"
mkdir -p "$ORB_RUN_DATA"
lower() { sleep 4; powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name like 'Godot%'\" | Where-Object { \$_.CommandLine -like '*$1*' } | ForEach-Object { (Get-Process -Id \$_.ProcessId).PriorityClass='BelowNormal' }" >/dev/null 2>&1; }
for t in c0 c1; do
  D="$(bash "$GR" --fresh --where)"
  echo "== $t data fresh folder made"
  cd "$SP/$t" || exit 1
  ORB_RUN_DATA="$D" timeout 900 bash "$GR" --path "$SP/$t" --import > "$SP/chase_${t}_import.log" 2>&1 &
  p=$!; lower "scratchpad/$t"; wait $p; echo "import $t rc=$?"
  echo "START $t $(date +%T)"
  ORB_RUN_DATA="$D" timeout 3600 bash "$GR" --path "$SP/$t" --script res://render/camera/tests/chase_rush_check.gd > "$SP/chase_${t}.log" 2>&1 &
  p=$!; lower "scratchpad/$t"; wait $p; echo "END $t rc=$? $(date +%T)"
  cd "$SP" || exit 1
done
echo chase-done
