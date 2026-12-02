#!/bin/sh
# wq_go.sh <scratchpad>: the well-latch probe on $NS/wq (main ef97d9a4 + well x3 + snap), first as parked, then with the one line.
# One Godot job at a time (2 processes), below normal, a fresh data folder each.
set -u
powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$$/winpid)).PriorityClass = 'BelowNormal'"
NS="${1:?scratchpad}"; O="$NS/wqo"; mkdir -p "$O"
cd "$NS/wq" || exit 1
case "$(pwd -P)" in */scratchpad/wq) ;; *) echo refusing; exit 1 ;; esac
cp "$NS/kick/latch_probe.gd" sim/core/tools/latch_probe.gd || exit 1
run() {   # tag args...
  n="$1"; shift
  rm -rf "${NS:?}/wqdata_$n"
  s=$(date +%s); ORB_RUN_DATA="$NS/wqdata_$n" timeout 1800 bash tools/godot-run.sh --headless --path . "$@" > "$O/$n.out" 2>&1
  echo "$n: exit $? in $(( $(date +%s) - s )) s; script errors $(grep -c 'SCRIPT ERROR' "$O/$n.out")"
}
[ -d .godot ] || run import --import
run probe_parked --script res://sim/core/tools/latch_probe.gd
grep -h "^RESULT\|own first" "$O/probe_parked.out"
echo "wq go done"
