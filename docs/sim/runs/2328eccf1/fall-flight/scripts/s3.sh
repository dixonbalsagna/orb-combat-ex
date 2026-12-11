#!/bin/sh
# s3: the gates on the fall-flight tree (switch off on main): horde gates, load split, the full record run; the golden cold against main's; parity (below normal)
. "<scratchpad>/ff/lib.sh"
powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$BASHPID/winpid)).PriorityClass = 'BelowNormal'"   # long runs give way (every lane)
( intree w
  ci g_horde 'node tools/gate.mjs -- "$GODOT" --headless --path . --script res://sim/director/tools/horde_check.gd'
  ci g_lone 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/director/tools/horde_lone_check.gd'
  ci g_body 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/horde_body_check.gd'
  ci g_build 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/horde_build_check.gd'
  ci g_build_neg 'node tools/gate.mjs -- "$GODOT" --headless --path . --script res://sim/core/tools/horde_build_check.gd -- --negative-control'
  ci g_jump 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/horde_gates.gd -- --jump-row'
  ci g_jump_neg 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/horde_gates.gd -- --jump-row --negative-control'
  ci g_split 'node tools/gate.mjs -- "$GODOT" --headless --path . --script res://sim/core/tools/load_split.gd'
  ci g_split_neg 'node tools/gate.mjs -- "$GODOT" --headless --path . --script res://sim/core/tools/load_split.gd -- --negative-control'
  ci g_sound 'node tools/gate.mjs -- "$GODOT" --headless --path . --script res://audio/tools/horde_sound_check.gd'
  ci g_full 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/fall_flight_check.gd -- --full'
  echo LANE A DONE ) > "$O/s3_laneA.log" 2>&1 &
( intree w
  git show base:sim/core/test/golden.json > "$O/golden_main.json"
  gold golden_cold gold_1
  cmp -s "$O/golden_main.json" "$O/golden_cold.json" && echo "golden: the fall-flight tree's cold run is main's file byte for byte, sha256 $(sha256sum < "$O/golden_main.json" | cut -c1-64)" || echo "golden: DIFFERS from main's"
  git checkout -q ff2 -- sim/core/test/golden.json
  ci g_ci 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/fall_flight_check.gd'
  ci g_ci_neg 'node tools/gate.mjs --verdict -- "$GODOT" --headless --path . --script res://sim/core/tools/fall_flight_check.gd -- --negative-control'
  echo LANE B DONE ) > "$O/s3_laneB.log" 2>&1 &
( intree w; powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$BASHPID/winpid)).PriorityClass = 'BelowNormal'"
  ci g_parity 'node tools/gate.mjs -- "$GODOT" --headless --path . --script res://sim/core/tools/parity.gd'
  echo LANE C DONE ) > "$O/s3_laneC.log" 2>&1 &
wait
cat "$O/s3_laneA.log" "$O/s3_laneB.log" "$O/s3_laneC.log"
echo S3 DONE
