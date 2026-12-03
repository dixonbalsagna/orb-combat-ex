#!/bin/sh
# fw_rest.sh <scratchpad>: the rest of F7 (a)'s read after the EP's quiet window stopped it. The tree $NS/fw already has the six rows, the lever
# and its import. The lever's default arm stopped at 22 of 24: seeds 1023 and 1024 run alone and their WAVE lines join hard_lever_default.out;
# then the lever's swap arm, all 24. One Godot job at a time (2 processes), below normal, a fresh data folder each.
set -u
powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$$/winpid)).PriorityClass = 'BelowNormal'"
NS="${1:?scratchpad}"; O="$NS/fwo"
cd "$NS/fw" || exit 1
case "$(pwd -P)" in */scratchpad/fw) ;; *) echo refusing; exit 1 ;; esac
grep -q "SimFlee.latch" sim/core/sim.gd || { echo "the lever isn't in the tree: stop"; exit 1; }
run() {   # tag args...
  n="$1"; shift
  rm -rf "${NS:?}/fwdata_$n"
  s=$(date +%s); ORB_RUN_DATA="$NS/fwdata_$n" timeout 7200 bash tools/godot-run.sh --headless --path . "$@" > "$O/$n.out" 2>&1
  echo "$n: exit $? in $(( $(date +%s) - s )) s; script errors $(grep -c 'SCRIPT ERROR' "$O/$n.out"); WAVE lines $(grep -c '^WAVE {' "$O/$n.out")"
}
run lever_default_rest --script res://qa/godot/onarm_probe2.gd -- --level=hard --arm=default 2 1023
if [ "$(grep -c '^WAVE {' "$O/lever_default_rest.out")" = "2" ]; then
  grep -E '^(WAVE |WAVE_RUN )' "$O/lever_default_rest.out" >> "$O/hard_lever_default.out"
  echo "hard_lever_default.out now has $(grep -c '^WAVE {' "$O/hard_lever_default.out") WAVE lines"
fi
run hard_lever_swap --script res://qa/godot/onarm_probe2.gd -- --level=hard --arm=swap 24 1001
grep -h '^WAVE_RUN' "$O"/hard_*.out "$O/lever_default_rest.out" | cut -c1-300
echo "fw rest done"
