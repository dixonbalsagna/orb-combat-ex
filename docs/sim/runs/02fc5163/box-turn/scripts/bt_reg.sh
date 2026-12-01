#!/bin/sh
# bt_reg.sh <scratchpad>: regression runs on the box-turn tree, one Godot job at a time, below normal: swing_check, then the golden
# (moves against main's), then the golden's first swing tick per planet entry (scratch probe).
set -u
NS="${1:?scratchpad}"
sh "$NS/bt_go.sh" "$NS" swing --script res://sim/director/tools/swing_check.gd
grep -E "^FAIL|SWING:" "$NS/bto/swing.txt" | head -8 | cut -c1-220
sh "$NS/bt_go.sh" "$NS" golden --script res://sim/core/tools/golden.gd
grep "wrote res://" "$NS/bto/golden.txt" | cut -c1-160
cp "$NS/bt/sim/core/test/golden.json" "$NS/bto/golden_bt.json"
git -C "/c/Users/<user>/Documents/Claude Proj/Breakers-Like" show HEAD:sim/core/test/golden.json > "$NS/bto/golden_main.json"
python -I "$NS/kick/golden_moves.py" "$NS/bto/golden_main.json" "$NS/bto/golden_bt.json" > "$NS/bto/moves_bt.txt"
grep -c MOVES "$NS/bto/moves_bt.txt"; grep MOVES "$NS/bto/moves_bt.txt" | cut -c1-200
cp "$NS/bto/golden_main.json" "$NS/bt/sim/core/test/golden.json"
echo "bt reg done"
