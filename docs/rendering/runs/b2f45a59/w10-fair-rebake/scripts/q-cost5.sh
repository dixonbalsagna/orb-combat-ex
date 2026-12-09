#!/bin/bash
# a slow machine on the wall clock (--wallslow: play's least slice, no frame room, real microseconds), main and the fix back to back
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
echo "== q-cost5 $(date '+%a %H:%M') load before: $(tasklist //FI "IMAGENAME eq Godot*" | grep -c Godot) Godot processes" >> "$W/out/results.txt"
one(){ for v in baseT3 fixT3; do cp "$W/var/tf-$v.gd" "$W/pr2/render/core/tile_field.gd" || exit 1; TL=600 bash "$W/run.sh" pr2 "c5$1-$v-s$2" feet_check -- $3 --wallslow --seeds=$2; done; }
one b 2 "--size=big --split"
one b 5 "--size=big --split"
one b 10 "--size=big --split"
one s 5 "--size=small --split"
one s 8 "--size=small --split"
one d 2 ""
echo "QCOST5DONE $(date '+%H:%M')" >> "$W/out/results.txt"
