#!/bin/sh
# s5: the fall-flight check (CI, negative, full) on ff3; the combined tree (roof-start + fall-flight + Encounter's roof-send-horde): roof-start's row, Encounter's horde check, the full check
. "<scratchpad>/ff/lib.sh"
read MYW < /proc/$$/winpid; powershell -NoProfile -Command "(Get-Process -Id $MYW).PriorityClass = 'BelowNormal'"   # long runs give way: every lane inherits
( intree w
  ci h_ci 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/fall_flight_check.gd'
  ci h_neg 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/fall_flight_check.gd -- --negative-control'
  echo LANE A DONE ) > "$O/s5_laneA.log" 2>&1 &
( intree w
  ci h_full 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/fall_flight_check.gd -- --full'
  echo LANE B DONE ) > "$O/s5_laneB.log" 2>&1 &
( intree co; imp co1
  ci c_build 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/horde_build_check.gd'
  ci c_horde 'node tools/gate.mjs -- "$GODOT" --headless --path . --script res://sim/director/tools/horde_check.gd'
  ci c_full 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/fall_flight_check.gd -- --full'
  echo LANE C DONE ) > "$O/s5_laneC.log" 2>&1 &
wait
cat "$O/s5_laneA.log" "$O/s5_laneB.log" "$O/s5_laneC.log"
echo S5 DONE
