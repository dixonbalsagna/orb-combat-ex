#!/bin/bash
# the reach fix, first look: the four seeds that differed, with a line per node that still does (one job at a time, each under a limit)
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
echo "== q-v3 $(date '+%a %H:%M') on b2f45a591 + fix (reach, supersede, mid-bake, part into)" >> "$W/out/results.txt"
TL=420 bash "$W/prrun.sh" dbg v3-dbg-small -- --size=small --split --seeds=3,7
TL=420 bash "$W/prrun.sh" dbg v3-dbg-def-slow -- --slow --seeds=2,8
echo "QV3DONE" >> "$W/out/results.txt"
