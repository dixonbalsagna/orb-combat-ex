#!/bin/sh
# bt_full.sh <scratchpad>: on the full box-turn tree (box-turn + the grant + World's park + the lane fix): swing_check, the golden (moves against
# main's), and the golden with the lane gate taken out (what the lane fix alone moves). One Godot job at a time, below normal.
set -u
NS="${1:?scratchpad}"; T="$NS/bt"
sh "$NS/bt_go.sh" "$NS" f_swing --script res://sim/director/tools/swing_check.gd
grep -E "^FAIL|SWING:" "$NS/bto/f_swing.txt" | cut -c1-200
sh "$NS/bt_go.sh" "$NS" f_golden --script res://sim/core/tools/golden.gd
cp "$T/sim/core/test/golden.json" "$NS/bto/golden_full.json"
python -I "$NS/kick/golden_moves.py" "$NS/bto/golden_main.json" "$NS/bto/golden_full.json" > "$NS/bto/moves_full.txt"
echo "full: moved against main $(grep -c MOVES "$NS/bto/moves_full.txt")"; grep MOVES "$NS/bto/moves_full.txt" | cut -c1-200
python -I - "$T/sim/core/fighter.gd" <<'PY'
import sys
p=sys.argv[1]; t=open(p,encoding="utf-8",newline="").read()
a="\tif SimDepth.clearStreet(z0, f.z) and not SimBox.lineTurned(S):\n"
assert t.count(a)==1; open(p,"w",encoding="utf-8",newline="").write(t.replace(a,"\tif SimDepth.clearStreet(z0, f.z):\n")); print("lane gate taken out")
PY
sh "$NS/bt_go.sh" "$NS" f_golden_nolane --script res://sim/core/tools/golden.gd
cp "$T/sim/core/test/golden.json" "$NS/bto/golden_nolane.json"
cp "$NS/fighter_with_lane_fix.gd" "$T/sim/core/fighter.gd" && cmp -s "$T/sim/core/fighter.gd" "$NS/fighter_with_lane_fix.gd" && echo "lane gate put back"
python -I "$NS/kick/golden_moves.py" "$NS/bto/golden_nolane.json" "$NS/bto/golden_full.json" > "$NS/bto/moves_lane_only.txt"
echo "the lane fix alone moves $(grep -c MOVES "$NS/bto/moves_lane_only.txt")"; grep MOVES "$NS/bto/moves_lane_only.txt" | cut -c1-200
cp "$NS/bto/golden_main.json" "$T/sim/core/test/golden.json"
echo "bt full done"
