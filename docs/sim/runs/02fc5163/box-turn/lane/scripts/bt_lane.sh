#!/bin/sh
# bt_lane.sh <scratchpad>: the lane fix on the box-turn tree with World's park: import; box_turn_check and its negative control; World's
# BOXTURNWORLD; then box_turn_check again with the lane gate taken back out of fighter.gd (a hand negative control for the lane row), and put back.
set -u
NS="${1:?scratchpad}"; T="$NS/bt"
sh "$NS/bt_go.sh" "$NS" l_import --import
sh "$NS/bt_go.sh" "$NS" l_check --script res://sim/core/tools/box_turn_check.gd
grep -E "^FAIL|^lane walk|street lane|BOX TURN" "$NS/bto/l_check.txt" | cut -c1-230
sh "$NS/bt_go.sh" "$NS" l_neg --script res://sim/core/tools/box_turn_check.gd -- --negative-control
grep -E "negative" "$NS/bto/l_neg.txt" | cut -c1-160
sh "$NS/bt_go.sh" "$NS" l_world --script res://sim/world/tools/box_turn_world_check.gd
grep -E "^FAIL|wall:|BOXTURNWORLD|check\(s\) failed" "$NS/bto/l_world.txt" | cut -c1-260
cp "$T/sim/core/fighter.gd" "$NS/fighter_with_lane_fix.gd" || exit 1
python -I - "$T/sim/core/fighter.gd" <<'PY'
import sys
p=sys.argv[1]; t=open(p,encoding="utf-8",newline="").read()
a="\tif SimDepth.clearStreet(z0, f.z) and not SimBox.lineTurned(S):\n"
assert t.count(a)==1; open(p,"w",encoding="utf-8",newline="").write(t.replace(a,"\tif SimDepth.clearStreet(z0, f.z):\n")); print("lane gate taken out")
PY
sh "$NS/bt_go.sh" "$NS" l_without --script res://sim/core/tools/box_turn_check.gd
grep -E "^lane walk|street lane|BOX TURN" "$NS/bto/l_without.txt" | cut -c1-230
cp "$NS/fighter_with_lane_fix.gd" "$T/sim/core/fighter.gd" && cmp -s "$T/sim/core/fighter.gd" "$NS/fighter_with_lane_fix.gd" && echo "lane gate put back"
echo "bt lane done"
