#!/bin/bash
# after the verify: the two web builds (main, the fix), the look-gate captures, the show-time pair, the gate set, the cost run. One job at a time.
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
R="$W/out/results.txt"
echo "== q-next $(date '+%a %H:%M')" >> "$R"
timeout 900 bash "$W/export.sh" base
timeout 900 bash "$W/export.sh" fix
# seed 8 big on the slow fill, ticks 331 to 430 (the trench cut at tick 346): Reduce flashing first, then normal
for m in r n; do
  for t in base fix; do
    if [ "$m" = n ]; then bash "$W/cw.sh" "$t" "$t-$m" 330 100 "bigplanet=1&slowfill=1" normal; else bash "$W/cw.sh" "$t" "$t-$m" 330 100 "bigplanet=1&slowfill=1"; fi
  done
done
echo "QCAPDONE $(date '+%H:%M')" >> "$R"
TL=900 bash "$W/prrun.sh" baseL lat3-base-big-slow -- --size=big --split --slow
TL=900 bash "$W/prrun.sh" fixL lat3-fix-big-slow -- --size=big --split --slow
TL=600 bash "$W/prrun.sh" baseL lat3-base-def-slow -- --slow
TL=600 bash "$W/prrun.sh" fixL lat3-fix-def-slow -- --slow
TL=900 bash "$W/prrun.sh" baseL lat3-base-big-steady -- --size=big --split
TL=900 bash "$W/prrun.sh" fixL lat3-fix-big-steady -- --size=big --split
echo "QLAT3DONE $(date '+%H:%M')" >> "$R"
bash "$W/q-gate.sh"
bash "$W/q-wall3.sh"
echo "QNEXTDONE $(date '+%H:%M')" >> "$R"
