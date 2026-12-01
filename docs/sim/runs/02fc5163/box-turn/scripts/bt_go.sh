#!/bin/sh
# bt_go.sh <scratchpad> <tag> [script args...]: on the box-turn tree $NS/bt, import (if asked) and run one script. Below normal, one Godot job, a fresh data folder.
set -u
powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$$/winpid)).PriorityClass = 'BelowNormal'"
NS="${1:?scratchpad}"; TAG="${2:?tag}"; shift 2
O="$NS/bto"; mkdir -p "$O"
cd "$NS/bt" || exit 1
case "$(pwd -P)" in */scratchpad/bt) ;; *) echo refusing; exit 1 ;; esac
rm -rf "${NS:?}/btdata_$TAG"
s=$(date +%s)
ORB_RUN_DATA="$NS/btdata_$TAG" timeout 1800 bash tools/godot-run.sh --headless --path . "$@" > "$O/$TAG.txt" 2>&1
echo "$TAG: exit $? in $(( $(date +%s) - s )) s; parse errors $(grep -c 'Parse Error' "$O/$TAG.txt"); script errors $(grep -c 'SCRIPT ERROR' "$O/$TAG.txt")"
