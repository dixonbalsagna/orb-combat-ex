#!/bin/sh
# bt_dir.sh <scratchpad>: the director checks the grant's files have, then swing_check and the golden, on the box-turn tree (core + director).
# One Godot job at a time, below normal, a fresh data folder each.
set -u
NS="${1:?scratchpad}"
for c in knock_wall_check launch_cone_check arc_check walk_check phrase_check chase_tap_check beam_ai_check swing_check; do
  sh "$NS/bt_go.sh" "$NS" "d_$c" --script "res://sim/director/tools/$c.gd"
  grep -E "^FAIL|check\(s\) failed|checks? failed|: [0-9]+ failed|PASS|passed" "$NS/bto/d_$c.txt" | tail -3 | cut -c1-200
done
sh "$NS/bt_go.sh" "$NS" d_golden --script res://sim/core/tools/golden.gd
cp "$NS/bt/sim/core/test/golden.json" "$NS/bto/golden_dir.json"
python -I "$NS/kick/golden_moves.py" "$NS/bto/golden_main.json" "$NS/bto/golden_dir.json" > "$NS/bto/moves_dir.txt"
echo "moved against main: $(grep -c MOVES "$NS/bto/moves_dir.txt")"; grep MOVES "$NS/bto/moves_dir.txt" | cut -c1-200
cp "$NS/bto/golden_main.json" "$NS/bt/sim/core/test/golden.json"
echo "bt dir done"
