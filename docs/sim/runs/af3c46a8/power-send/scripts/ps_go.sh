#!/bin/sh
# ps_go.sh <scratchpad>: power-send diagnosis. Tree $NS/ps = a clean export of af3c46a8 (window 2). One Godot job at a time, below normal,
# a fresh data folder per run. 1) import. 2) power_check as shipped (expect CI's one FAIL), then with the fix (expect 0), and its
# --negative-control (expect 0).
set -u
powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$$/winpid)).PriorityClass = 'BelowNormal'"
NS="${1:?scratchpad}"; O="$NS/pso"; mkdir -p "$O"
cd "$NS/ps" || exit 1
case "$(pwd -P)" in */scratchpad/ps) ;; *) echo refusing; exit 1 ;; esac
WND="data/fight/wounds.json"; AIM="sim/director/beam_move.gd"; OV1="sim/world/plan.gd"; OV2="sim/world/planet_world.gd"

run() {   # run <name> <script> [args...]
  n="$1"; shift; sc="$1"; shift
  rm -rf "${NS:?}/psdata_$n"
  s=$(date +%s)
  ORB_RUN_DATA="$NS/psdata_$n" timeout 1500 bash tools/godot-run.sh --headless --path . --script "$sc" "$@" > "$O/$n.txt" 2>&1
  echo "$n: exit $? in $(( $(date +%s) - s )) s; script errors $(grep -c 'SCRIPT ERROR' "$O/$n.txt"); parse errors $(grep -c 'Parse Error' "$O/$n.txt")"
}

put() {   # put <pre|post> <file...>
  w="$1"; shift
  for f in "$@"; do cp "$NS/ps_$w/$f" "$f" || exit 1; done
}

rm -rf "${NS:?}/psdata_imp"
s=$(date +%s)
ORB_RUN_DATA="$NS/psdata_imp" timeout 1500 bash tools/godot-run.sh --headless --path . --import > "$O/import.txt" 2>&1
echo "import: exit $? in $(( $(date +%s) - s )) s; parse errors $(grep -c 'Parse Error' "$O/import.txt"); script errors $(grep -c 'SCRIPT ERROR' "$O/import.txt")"

# (the EP, 2026-12-01: no five-variant probe; the tree stays af3c46a8 as exported)
for f in "$WND" "$AIM" "$OV1" "$OV2"; do cmp -s "$f" "$NS/ps_post/$f" || { echo "not af3c46a8: $f"; exit 1; }; done
run check_shipped res://sim/core/tools/power_check.gd
grep -E "^FAIL|past it|^sends:|^POWER" "$O/check_shipped.txt"
cp sim/core/tools/power_check.gd "$NS/ps_power_check_shipped.gd" || exit 1
cp "$NS/pfix/sim/core/tools/power_check.gd" sim/core/tools/power_check.gd || exit 1
run check_fix res://sim/core/tools/power_check.gd
grep -E "^FAIL|past it|a curve|^sends:|^POWER" "$O/check_fix.txt"
run check_fix_neg res://sim/core/tools/power_check.gd -- --negative-control
grep -E "^FAIL|^sends:|^POWER" "$O/check_fix_neg.txt"
cp "$NS/ps_power_check_shipped.gd" sim/core/tools/power_check.gd
echo "ps go done"
