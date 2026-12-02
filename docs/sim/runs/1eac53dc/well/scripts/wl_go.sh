#!/bin/sh
# wl_go.sh <scratchpad> <step>...: the gravity well's runs in the scratch tree $NS/wl (main 1eac53dc + the well). One Godot job at a
# time (2 processes), below normal, a fresh data folder each. Steps: import, check (well_check), split (load_split), any other
# res:// script path. Outputs in $NS/wlo/<tag>.out.
set -u
powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$$/winpid)).PriorityClass = 'BelowNormal'"
NS="${1:?scratchpad}"; shift
O="$NS/wlo"; mkdir -p "$O"
cd "$NS/wl" || exit 1
case "$(pwd -P)" in */scratchpad/wl) ;; *) echo refusing; exit 1 ;; esac
run() {   # tag args...
  n="$1"; shift
  rm -rf "${NS:?}/wldata_$n"
  s=$(date +%s); ORB_RUN_DATA="$NS/wldata_$n" timeout 3600 bash tools/godot-run.sh --headless --path . "$@" > "$O/$n.out" 2>&1
  echo "$n: exit $? in $(( $(date +%s) - s )) s; script errors $(grep -c 'SCRIPT ERROR' "$O/$n.out")"
}
for st in "$@"; do
  case "$st" in
    import) run import --import ;;
    check) run well_check --script res://sim/core/tools/well_check.gd; grep -E "^(FAIL|well:|WELL:)" "$O/well_check.out" ;;
    split) run load_split --script res://sim/core/tools/load_split.gd; tail -3 "$O/load_split.out" ;;
    *) t=$(basename "$st" .gd); run "$t" --script "$st"; tail -4 "$O/$t.out" ;;
  esac
done
echo "wl go done"
