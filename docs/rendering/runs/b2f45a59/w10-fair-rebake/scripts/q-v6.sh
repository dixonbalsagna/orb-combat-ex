#!/bin/bash
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
echo "== q-v6 $(date '+%a %H:%M') fix + tile-sized footprint sampling with the rim cell" >> "$W/out/results.txt"
TL=420 bash "$W/prrun.sh" dbg v6-dbg-small -- --size=small --split --seeds=3,7
TL=420 bash "$W/prrun.sh" dbg v6-dbg-def-slow -- --slow --seeds=2,8
echo "QV6DONE" >> "$W/out/results.txt"
