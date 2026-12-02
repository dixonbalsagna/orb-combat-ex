#!/bin/sh
# wq_go2.sh <scratchpad>: the latch probe (tap and held) on $NS/wq as parked, then with kick/well_latch.py's line.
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
grep -q "tgt == null and not SimDir.approaching(f)" sim/core/well.gd && { echo "the line is already in: stop"; exit 1; }
run probe2_parked --script res://sim/core/tools/latch_probe.gd
grep -h "^RESULT" "$O/probe2_parked.out"
python -I "$NS/kick/well_latch.py" . || exit 1
run probe2_fixed --script res://sim/core/tools/latch_probe.gd
grep -h "^RESULT" "$O/probe2_fixed.out"
echo "wq go2 done"
