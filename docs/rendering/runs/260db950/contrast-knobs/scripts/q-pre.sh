#!/bin/bash
# before the captures: the web build for them (86d0af0cb + the knobs), a script check with every knob on, then the gate set with them off (as it ships)
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/ck"
echo "== q-pre $(date '+%a %H:%M')" >> "$W/out/results.txt"
bash "$W/export.sh" b86
TL=600 bash "$W/run.sh" main k-knobs-on feet_check -- --seeds=1 --calmstep --calmsnow --calmcrater
bash "$W/q-gate.sh"
echo "QPREDONE $(date '+%H:%M')" >> "$W/out/results.txt"
