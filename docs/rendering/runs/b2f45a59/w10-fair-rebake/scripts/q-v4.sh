#!/bin/bash
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
echo "== q-v4 $(date '+%a %H:%M') dbg with the store's parts at the node" >> "$W/out/results.txt"
TL=420 bash "$W/prrun.sh" dbg v4-dbg-small -- --size=small --split --seeds=3
TL=420 bash "$W/prrun.sh" dbg v4-dbg-def-slow -- --slow --seeds=8
echo "QV4DONE" >> "$W/out/results.txt"
