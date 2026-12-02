#!/bin/sh
# wl_net.sh <scratchpad>: Netcode's trial checks on $NS/wl exactly as CI runs them (ci.yml lines 760, 762, 860, 862): rollback seed 2 900 ticks
# and its negative control, desync --seeds=auto 720 ticks and its negative control. One Godot job at a time, below normal, a fresh data folder.
set -u
powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$$/winpid)).PriorityClass = 'BelowNormal'"
NS="${1:?scratchpad}"; O="$NS/wlnet"
rm -rf "${NS:?}/wlnet"; mkdir -p "$O"
cd "$NS/wl" || exit 1
case "$(pwd -P)" in */scratchpad/wl) ;; *) echo refusing; exit 1 ;; esac
export ORB_RUN_DATA="$NS/wlnetdata"
rm -rf "${NS:?}/wlnetdata"
one() {   # tag args...
  n="$1"; shift
  s=$(date +%s); timeout 3600 node tools/gate.mjs -- bash tools/godot-run.sh --headless --path . "$@" > "$O/$n.txt" 2>&1
  echo "$n: exit $? in $(( $(date +%s) - s )) s; $(grep -v '^$\|^WARNING\|^   at' "$O/$n.txt" | tail -2 | tr '\n' ' ' | cut -c1-320)"
  grep -E "^ *(ok|FAIL)" "$O/$n.txt" | cut -c1-220 | head -20
}
one rollback --script res://net/tools/rollback_check.gd -- --setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120
one rollback_neg --script res://net/tools/rollback_check.gd -- --setup=trial --seeds=2 --ticks=600 --hash-every=30 --profiles=p120,far --negative-control
one desync --script res://net/tools/desync_check.gd -- --setup=trial --seeds=auto --ticks=720 --profiles=lan,p120
one desync_neg --script res://net/tools/desync_check.gd -- --setup=trial --seeds=auto --ticks=720 --profiles=lan --negative-control
echo wl net done
