#!/bin/bash
# part = whole, every part, every size, steady clock and slow emulation (the probe tree, var/tf-ver.gd): one job at a time, each under a limit
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
echo "== q-ver3 $(date '+%a %H:%M') verify on b2f45a591 + fix (reach, supersede, mid-bake, part into, tile-sized sampling)" >> "$W/out/results.txt"
TL=900 bash "$W/prrun.sh" ver ver3-big-slow -- --size=big --split --slow
TL=600 bash "$W/prrun.sh" ver ver3-def-slow -- --slow
TL=600 bash "$W/prrun.sh" ver ver3-small-slow -- --size=small --split --slow
TL=600 bash "$W/prrun.sh" ver ver3-small -- --size=small --split
TL=900 bash "$W/prrun.sh" ver ver3-big -- --size=big --split
TL=600 bash "$W/prrun.sh" ver ver3-def
echo "QVER3DONE $(date '+%H:%M')" >> "$W/out/results.txt"
