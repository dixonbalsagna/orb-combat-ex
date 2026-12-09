#!/bin/bash
# run.sh <tree> <tag> <script in render/tools, or a res:// path> [-- args]: one Godot job on w10/<tree> (imported first, once), headless,
# below-normal, a fresh data folder each run; the result line to w10/out/results.txt. Window 10 fair rebake (Rendering, scratch).
P="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
tree="$1"; tag="$2"; sc="$3"; shift 3
T="$P/$tree"; O="$P/out"
cd "$T" || exit 1
if [ ! -f "$O/$tree.imported" ]; then
  export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
  bash "$G" --headless --path . --import > "$O/$tree-import.log" 2>&1; echo "$tree import exit $?" >> "$O/results.txt"; touch "$O/$tree.imported"
fi
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
case "$sc" in res://*) s2="$sc" ;; *) s2="res://render/tools/$sc.gd" ;; esac
# every run under a time limit (TL seconds, default 1200): a script that fails to compile leaves Godot idling in the main scene for ever
s=$(date +%s); timeout --kill-after=15 "${TL:-1200}" bash "$G" --headless --path . --script "$s2" "$@" > "$O/$tag.log" 2>&1; e=$?
cf=""; grep -qE "Compilation failed|Parse Error" "$O/$tag.log" && cf=" COMPILE-FAILED"; [ "$e" = 124 ] && cf="$cf TIMED-OUT"
echo "$tag ($tree: $sc $*) exit $e$cf ($(( $(date +%s) - s )) s): $(grep -E '^(ok|FAIL)' "$O/$tag.log" | tail -1)" >> "$O/results.txt"
