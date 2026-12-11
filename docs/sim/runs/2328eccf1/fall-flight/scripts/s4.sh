#!/bin/sh
# s4: the touch-0 difference probed (refills free, then held); roof-start's horde_build_check on its tree
. "<scratchpad>/ff/lib.sh"
( intree w; ci p_free 'bash tools/godot-run.sh --headless --path . --script res://sim/core/tools/fall_flight_check.gd -- --probe=0,1,free' ) &
( intree w; ci p_held 'bash tools/godot-run.sh --headless --path . --script res://sim/core/tools/fall_flight_check.gd -- --probe=0,1' ) &
( intree rs; imp rs1; ci rs_build 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/horde_build_check.gd' ) &
wait
for n in p_free p_held; do grep "^probe" "$O/$n.txt"; done
echo S4 DONE
