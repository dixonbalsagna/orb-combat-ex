#!/bin/sh
# lib.sh: fall-flight runners. Every Godot run through the tree's own tools/godot-run.sh, headless, a NEW data folder each.
SP="<scratchpad>"; W="$SP/ff"; O="$W/out"; DD="$W/data"
mkdir -p "$O" "$DD"
below() { powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$$/winpid)).PriorityClass = 'BelowNormal'"; }
intree() { cd "$W/$1" || exit 1; case "$(pwd -P)" in */scratchpad/ff/*) ;; *) echo refusing; exit 1 ;; esac; }
summ() { n="$1"; code="$2"; s="$3"; echo "$n: exit $code in $(( $(date +%s) - s )) s; FAIL $(grep -c '^FAIL' "$O/$n.txt"); real script errors $(grep 'SCRIPT ERROR' "$O/$n.txt" | grep -v -c 'no SCRIPT ERROR'); $(grep -v '^$\|^WARNING\|^ERROR\|^   at\|^Please\|^Godot Engine\|leaked\|^gate:\|^ *GDScript\|^ *\[' "$O/$n.txt" | tail -1 | cut -c1-130)"; }
imp() { d="$DD/imp_$1"; [ -e "$d" ] && { echo "exists $d"; return; }; s=$(date +%s); ORB_RUN_DATA="$d" timeout 1500 bash tools/godot-run.sh --headless --path . --import > "$O/imp_$1.txt" 2>&1; echo "imp_$1: exit $? in $(( $(date +%s) - s )) s"; }
ci() { n="$1"; line="$2"; d="$DD/$n"; [ -e "$d" ] && { echo "exists $d"; return; }; cmd=$(printf '%s' "$line" | sed 's|"\$GODOT"|bash tools/godot-run.sh|'); s=$(date +%s); ORB_RUN_DATA="$d" timeout 3000 sh -c "$cmd" > "$O/$n.txt" 2>&1 < /dev/null; summ "$n" $? $s; }
gold() { n="$1"; d="$DD/$2"; s=$(date +%s); ORB_RUN_DATA="$d" timeout 3600 bash tools/godot-run.sh --headless --path . --script res://sim/core/tools/golden.gd > "$O/$n.txt" 2>&1; code=$?; cp sim/core/test/golden.json "$O/$n.json"; echo "$n: exit $code in $(( $(date +%s) - s )) s; errors $(grep -c 'SCRIPT ERROR' "$O/$n.txt"); sha256 $(sha256sum < "$O/$n.json" | cut -c1-64)"; }
