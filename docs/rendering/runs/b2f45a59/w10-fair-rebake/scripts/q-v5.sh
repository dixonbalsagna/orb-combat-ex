#!/bin/bash
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
echo "== q-v5 $(date '+%a %H:%M') dbg asks and stores of the tile" >> "$W/out/results.txt"
TL=420 bash "$W/prrun.sh" dbg v5-dbg-small -- --size=small --split --seeds=3
echo "QV5DONE" >> "$W/out/results.txt"
